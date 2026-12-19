# Simulink 量産開発テンプレート

モデルを「設計書 兼 ソースコードの元」として扱い、要件・モデル・生成コード・テスト結果の対応を、後から証明・再現できるようにするためのリポジトリです。

## 原則

1. **モデルが正**: 生成コードは手修正しない。直すときはモデルを直す。
2. **部品単位で分割**: 1モデル1担当を基本とし、`.slx` の並行編集を避ける。
3. **要件まで辿れる**: すべての変更を Issue と要件IDに紐付ける。
4. **main は常にリリース可能**: 変更は PR 経由のみ。レビューと CI の合格を必須とする。
5. **リリースは再現できる**: タグごとに、ソース、ツールの版、生成コード、検証結果を固定する。
6. **派生をコピーで作らない**: 差分はバリアントと適合定数で吸収する。

## フォルダー構成

| パス | 内容 |
|---|---|
| `requirements/` | 要件 (サンプルは Markdown。Requirements Toolbox があれば `.slreqx`) |
| `models/top/` | コード生成の対象となる最上位モデル |
| `models/components/` | 参照モデル |
| `libraries/` | 共通ブロックのライブラリ |
| `data/` | データディクショナリ (`.sldd`)、共通のコンフィギュレーション設定 |
| `tests/` | テスト (`.mldatx`、`.m`)、期待値 |
| `config/` | モデルアドバイザーの設定 |
| `scripts/` | プロジェクト作成などのスクリプト |
| `work/`、`results/` | キャッシュ、生成コード、検証結果 (Git 管理外) |

## 初期設定

1. `.github/CODEOWNERS` の 担当者を確認する (組織で使う場合はチーム名に変更)。
2. MATLAB で `SimulinkProduction.prj` を開く (プロジェクトは作成済み)。
3. Simulink Check を使う場合は、モデルアドバイザーの設定を `config/modelAdvisor.json` に保存する (MAB/JMAAB と社内ルール)。
4. `MATLAB_RELEASE` に使用するリリースを 1 行で記入する (現在: `R2026b`)。
5. CI は PR の作成・更新時と main への反映時に自動で動く。リリース用のコード生成には、バッチライセンストークンを Secret `MLM_LICENSE_TOKEN` に登録する。
6. GitHub の設定で main を保護する ([CONTRIBUTING.md](CONTRIBUTING.md) を参照)。

> **注意**: 公開リポジトリに自分の PC を self-hosted runner として登録しない。第三者の PR のコードが実行されるおそれがある。
> 実際の製品のモデルや要件は、公開リポジトリに置かない。

## ローカルでの実行

```matlab
buildtool check     % ガイドラインチェック
buildtool test      % テスト
buildtool codegen   % コード生成
```

必要な製品:

| タスク | 製品 |
|---|---|
| `check` | Simulink。ガイドラインチェックには Simulink Check と設定ファイルも必要で、ない場合は「未実施」と表示する |
| `test` | Simulink (`.mldatx` のテストを追加する場合は Simulink Test) |
| `codegen` | コード生成製品 (Embedded Coder など) |

## サンプル: 速度 PI 制御

![PI 制御モデル](docs/pi_controller.png)

| 対象 | ファイル |
|---|---|
| 要件 | `requirements/requirements.md` |
| 部品モデル | `models/components/pi_controller.slx` |
| 最上位モデル | `models/top/speed_control_top.slx` |
| 定数と共通設定 | `data/control_params.sldd` |
| 単体テスト | `tests/tPiController.m` (要件IDをタグに設定) |
| 要件とテストの対応確認 | `tests/tTraceability.m` |

## ライセンス

[MIT License](LICENSE)
