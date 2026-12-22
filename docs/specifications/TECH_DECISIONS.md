# 技術構成・技術判断

## 原則
技術スタックはAIが推測で決めない。まず `Gemfile`、`Gemfile.lock`、`.ruby-version`、DB設定、既存コード、READMEを確認する。

## 現時点の扱い
Issue #4でRuby on RailsとPostgreSQLを採用し、最小構成のアプリケーションを作成した。実際のRuby・Rails・Gemのバージョンは `.ruby-version`、`Gemfile`、`Gemfile.lock` を参照する。デプロイ先は未決定。

React、追加Gem、外部API、ストレージ、認証サービス等を導入する場合は、導入理由、代替案、無料枠・料金、制限、移行可能性を先に提示する。

記録ページの編集操作を実現するため、ユーザーの選択を受けてReactを編集画面だけに導入した。React/React DOMはnpm依存として、esbuildでRailsのアセットにバンドルする。認証、フォーム送信、データ保存・認可はRailsが引き続き担当し、タイムラインを含む他画面はReact化しない。Node.jsとnpmは開発時のビルドに必要だが、追加Gemや外部サービスは導入しない。Reactとesbuildは無料のオープンソースであり、npmパッケージ取得時の通信以外に外部APIや利用料金はない。依存バージョンは `package-lock.json` で固定する。

## 変更禁止の考え方
既存の採用技術を理由なく置き換えない。技術変更が必要な場合は、影響範囲と移行案を提示し、承認を待つ。
