<p align="center">
  <img src="docs/assets/icon.png" alt="" width="128" height="128">
</p>

<h1 align="center">Cairn</h1>

<p align="center">
  一款本地优先的家庭资产记录 App，支持 Mac、iPhone 和 iPad。
</p>

<p align="center">
  <a href="https://github.com/zhuangqh/cairn/releases/latest"><b>下载 Mac 版</b></a> ·
  <a href="https://zhuangqh.github.io/cairn/">官网</a> ·
  <a href="README.md">English</a>
</p>

<p align="center">
  <img alt="macOS 14+ · iOS / iPadOS 17+" src="https://img.shields.io/badge/macOS%2014%2B%20%C2%B7%20iOS%2FiPadOS%2017%2B-2D5A47">
  <img alt="SwiftUI + SwiftData" src="https://img.shields.io/badge/SwiftUI%20%2B%20SwiftData-A8834A">
  <a href="LICENSE"><img alt="License: Apache 2.0" src="https://img.shields.io/badge/license-Apache%202.0-5F6862"></a>
</p>

Cairn 用来记录家里每个人名下的资产：银行账户、证券持仓、房子、车和数码设备，支持任意货币。
每月录入一次最新余额，Cairn 会把所有资产折算成同一种本位币，显示总额的变化，并保留历史记录。
所有数据只保存在你自己的设备上。

<table>
  <tr>
    <td align="center"><img src="docs/assets/screens/ios-dashboard-zh-Hans.png" alt="仪表盘" width="150"><br><sub>仪表盘</sub></td>
    <td align="center"><img src="docs/assets/screens/ios-batch-zh-Hans.png" alt="每月快照录入" width="150"><br><sub>每月快照</sub></td>
    <td align="center"><img src="docs/assets/screens/ios-assets-zh-Hans.png" alt="按成员和币种查看资产" width="150"><br><sub>金融资产</sub></td>
    <td align="center"><img src="docs/assets/screens/ios-possessions-zh-Hans.png" alt="实物资产" width="150"><br><sub>实物资产</sub></td>
    <td align="center"><img src="docs/assets/screens/ios-achievements-zh-Hans.png" alt="财富纪念册" width="150"><br><sub>财富纪念册</sub></td>
  </tr>
</table>

## 功能

- **仪表盘与历史。** 总资产、月度变化、趋势图，以及按成员、币种和资产类型的构成。
- **每月快照。** 一张表列出所有持仓，并预填上月数值。只改有变动的几行，一次全部保存。
- **家庭成员与账户。** 为每位家人添加账户，以及账户里的各项持仓。一个账户可以持有多种货币。
- **多币种汇总。** 按欧洲央行公开汇率折算成本位币。每个月的汇率随快照一起保存，历史总额不会因汇率变动而改变。
- **实物资产。** 记录房子、车、数码设备等物品的购入价和照片，照片在本机完成抠图。
- **财富纪念册。** 为财富里程碑、单月最大增长和连续记录的月数点亮奖章。分享卡片不显示任何金额。
- **备份。** 所有数据可以导出为一个 `.cairn` 文件，也可以从中恢复。
- **支持英文和简体中文。**

## 隐私

数据保存在本地 SwiftData 数据库里，iCloud 同步保持关闭。Cairn 只有两种网络请求：从
[Frankfurter](https://frankfurter.dev) 获取公开汇率，以及 Mac 版向本项目在 GitHub 上的发布信息检查新版本。两者都不会发送你的数据，检查更新可以在设置里关闭。没有账号、没有统计、没有广告。

## 安装

- **Mac**：从 [Releases](https://github.com/zhuangqh/cairn/releases/latest) 下载最新的 `.dmg`，把 Cairn 拖进「应用程序」。目前安装包还没有经过 Apple 公证，第一次打开会被 macOS 拦下：先尝试打开 Cairn，再前往「系统设置 › 隐私与安全性」点按**仍要打开**。在 macOS 14 上，改为按住 Control 点按它，再选择**打开**。
- **iPhone 和 iPad**：用 Xcode 和免费的 Personal Team 从源码构建。

### 更新

Mac 版 Cairn 每天检查一次新版本，安装前会先征得你的同意。你也可以选择菜单栏的 **Cairn › 检查更新…**，或在设置里关闭每日检查。

Cairn 0.3.0 及更早的版本不能自行更新。请手动下载一次最新的 `.dmg`，替换「应用程序」里的 Cairn，数据会保留。稳妥起见，可以先在设置里导出一份备份。

## 从源码构建

需要 Xcode 26 或更新版本、[XcodeGen](https://github.com/yonaskolb/XcodeGen) 和 [SwiftLint](https://github.com/realm/SwiftLint)。

```sh
brew install xcodegen swiftlint
make gen     # 生成 Cairn.xcodeproj
make build   # 构建 macOS 版
make test    # 运行单元测试
```

iOS 构建、截图和发布流程见[开发指南](docs/development.md)，贡献约定见 [AGENTS.md](AGENTS.md)。

## 许可证

Apache License 2.0，详见 [LICENSE](LICENSE) 和 [NOTICE](NOTICE)。
