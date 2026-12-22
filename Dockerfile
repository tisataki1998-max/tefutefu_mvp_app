# syntax=docker/dockerfile:1

# ==============================================================================
# バージョン指定（てふてふ MVP アプリ用）
# - Ruby      : 3.3.14
# - Rails     : 8.1.4.1（~> 8.1.4, >= 8.1.4.1 / 最新安定版）
# - DB        : PostgreSQL 16（compose.yaml 側で postgres:16 を起動）
# - Node.js   : 20.x（esbuild / JavaScript ビルド用）
# - 公開ポート: 3000（ローカルホスト http://localhost:3000）
# ==============================================================================
ARG RUBY_VERSION=3.3.14
FROM ruby:${RUBY_VERSION}-slim

# アプリが想定する Rails / 接続先ポートの基準値
ENV RAILS_VERSION_SPEC="~> 8.1.4, >= 8.1.4.1" \
    RAILS_ENV="development" \
    PORT="3000" \
    BINDING="0.0.0.0" \
    APP_HOST="localhost:3000" \
    BUNDLE_PATH="/usr/local/bundle"

# ビルド・PostgreSQL接続・タイムゾーン等に必要なOSパッケージを導入
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y \
      build-essential \
      curl \
      git \
      libpq-dev \
      libyaml-dev \
      pkg-config \
      postgresql-client \
      tzdata && \
    # Node.js 20.x（package.json の engines: ">=20" に対応）+ Yarn
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install --no-install-recommends -y nodejs && \
    npm install -g yarn && \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*

WORKDIR /rails

# 依存関係ファイルを先にコピーしてキャッシュを効かせる
COPY Gemfile Gemfile.lock ./
RUN bundle install

# JavaScript パッケージがある場合のみインストール
COPY package.json yarn.lock* package-lock.json* ./
RUN if [ -f yarn.lock ]; then yarn install --frozen-lockfile; elif [ -f package.json ]; then npm ci; fi

# アプリ本体をコピー
COPY . .

# コンテナの待ち受けポート（ローカルホストの 3000 番に接続）
EXPOSE 3000

# 起動時にサーバーPID残骸を消し、0.0.0.0:3000 で Rails を起動
CMD ["bash", "-c", "rm -f tmp/pids/server.pid && bin/rails db:prepare && bin/rails server -b 0.0.0.0 -p 3000"]
