# Issue #19：GitHub ActionsでCI設定

GitHub Issue本文を仕様の正本として参照する。PR作成・更新時にテストとLintを自動実行するCIを構築する。

## このIssue固有の確認
- 既存のテスト・Lintコマンド、Ruby/Rails/PostgreSQLバージョン、依存インストール手順を調べる。
- 必要なジョブだけ作成し、重複したCIや不要なアクションを追加しない。
- GitHub Actionsの権限は最小限にする。秘密情報を不用意に渡さない。
- PR作成・更新時にテストとLintが実行され、結果が確認できることを検証する。
- mainへの取り込み制限（branch protection / ruleset）は、リポジトリ設定とプラン制限を確認してから提案する。設定変更は承認を得る。
## 完了確認
PRでテスト・Lintが自動実行され、成功・失敗がGitHub上で確認できること。ブランチ保護の設定状況も報告する。
