# Offline AI Chat

iPhone 15 / iOS 27.3向け。自分だけが開ける、オフラインAIチャット用iOSアプリのソース一式。

## なぜAppleの端末内モデルではないのか
iPhone 15（無印）はApple Intelligence / Foundation Modelsの対象外。そのため、小型モデルを端末内で動かす構成にした。

## 仕様
- Face ID / 端末パスコードでロック解除
- LocalLLMClient + llama.cpp で GGUFモデルを端末内推論
- モデル: Qwen2.5-1.5B-Instruct Q4_K_M（初回だけダウンロード、以後はオフライン）
- 会話内容を外部サーバーへ送るコードなし

## 未署名IPAの作り方
このフォルダをGitHubリポジトリに置き、Actionsの「Build unsigned IPA」を実行する。
完了後、Artifactsから `OfflineAIChat-unsigned.ipa` をダウンロードする。

## 注意
- 未署名IPAは、そのままでは通常のiPhoneにインストールできない。自分で署名する工程が別途必要。
- 初回のモデル取得には通信と約1GB前後の空き容量が必要。以後の会話はオフライン。
- 1.5Bモデルなので、大型AIほど賢くはない。速度・発熱・メモリは実機確認が必要。
- 「何でもできる」AIではない。モデルの能力の範囲で動く。
