# Mobile Travel Wallet｜随身旅行手册

[English](README.md) · 简体中文

把分散的机票、火车票、酒店凭证和预约整理成一份手机 PDF。出门时，一眼看到几点走、去哪儿、需要出示什么。

## 同一份 PDF，两种用法

1. **入境时出示行程。** 如果入境工作人员请你出示行程单，直接打开手机里的这份 PDF。先给对方看行程总览；如果还想看住宿、返程或离境安排，以及对应的预订原件，也都在同一份文件里。
2. **每天到现场出示门票。** 打开当天的行程，博物馆、展览、演出等已订门票按时间列在一起。到哪个入口，就点开哪张原票；有原始票码就直接展示给工作人员，不用在邮件里逐张找。

[![实际 PDF 的封面、行程总览和每日行程预览](docs/editorial-preview.png)](docs/Editorial_Travel_Wallet_Sample.pdf)

[打开示例 PDF](docs/Editorial_Travel_Wallet_Sample.pdf) · [查看 Skill](mobile-travel-wallet/SKILL.md)

## 它会整理什么

- **当天行程**：放大固定时间，把航站楼、站台和下一步放在好找的位置。
- **票据与住宿**：有原始票码才收录，保留完整凭证，可跳到地图和酒店电话。
- **待核事项**：资料缺失或互相矛盾时会明确标出。行程手册不替代登机牌或入境许可。

示例是虚构行程，没有有效票据。用户自己的文件保持私有。

## 怎么用

在支持 Agent Skills 的客户端安装 [`mobile-travel-wallet`](mobile-travel-wallet/) 文件夹。把预订文件或可读取的文件夹交给 Agent，然后说：

> 用 `$mobile-travel-wallet` 把这些预订做成一份简体中文的手机 PDF。保留原始票码，并标出还需要我核对的事项。

**默认只交付你指定的语言**，明确要求多种才出多份。支持简体中文、繁体中文、英文、日文、德文，也可按需适配其他语言。航空公司、酒店和场馆的原件不会被翻改。

## 本地运行示例

在装有 Swift 命令行工具的 macOS 上，从仓库根目录运行：

```sh
d=$(mktemp -d)
swift mobile-travel-wallet/scripts/build_editorial_pdf.swift \
  mobile-travel-wallet/assets/editorial-showcase.json \
  - "$d/wallet.pdf" "$d/qa"
open "$d/wallet.pdf"
```

生成真实行程时，用凭证 PDF 的路径替代 `-`。更多见[输入格式](mobile-travel-wallet/references/editorial-layout.md)、[设计和预览验收](mobile-travel-wallet/references/design-review.md)、[贡献指南](CONTRIBUTING.md)。许可证：[MIT](LICENSE)。
