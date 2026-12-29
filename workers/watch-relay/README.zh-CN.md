# 自建 Serlink 值守中继

中继连接你的 Mac 和 iPhone。SSH 凭据留在 Mac。无需开放 Mac 端口，也无需把 MCP 服务放到公网。

使用内置服务时，在 Mac 选择 **Serlink 官方中继**，在 iPhone 核对 `wss://relay.serlink.alkinum.com`。无需 Cloudflare 账号和中继密钥。以下步骤仅用于自建。默认的 `wrangler.jsonc` 不提供公开签发凭证的接口，和[官方服务](HOSTED.md)使用不同的部署入口。

## 准备

准备一个可以使用 Workers 和 SQLite Durable Objects 的 Cloudflare 账号。安装 Node.js 24 或更新版本，以及 `package.json` 指定的 pnpm。两端 Serlink 都要支持 Cloudflare Worker。

在源码仓库中进入 `workers/watch-relay`。如果使用独立压缩包，解压后进入包含 `wrangler.jsonc` 的目录。先运行本地测试。

```sh
pnpm install --frozen-lockfile
pnpm test
```

测试会在本机打包并运行临时中继，不需要登录 Cloudflare。

## 部署

1. 在 `wrangler.jsonc` 中为 `name` 选择独立的名称，避免覆盖账号中已有的 Worker。如果限流配置里的 `namespace_id` 已被其他服务使用，请换一个未占用的数字。
2. 使用安全随机源生成 32 个字节，编码为不带填充的 base64url，得到 43 个字符。保存在密码管理器中。每个中继使用不同的密钥。不要使用 Cloudflare API 令牌、SSH 密钥或保险库密码。
3. 如使用 Mac 本地剪贴板，可先关闭通用剪贴板和剪贴板历史，再运行下面的可选命令。它只将新密钥复制到剪贴板。保存后清空剪贴板。

   ```sh
   node -e 'process.stdout.write(require("node:crypto").randomBytes(32).toString("base64url"))' | pbcopy
   ```

4. 执行以下命令。核对账号和 Worker 名称，等第二条命令提示输入密钥时再粘贴。首次创建时允许 Wrangler 创建该名称的 Worker。写入密钥会发布一个版本，最后一条命令部署中继代码和 Durable Object。

   ```sh
   pnpm exec wrangler login
   pnpm exec wrangler secret put SERLINK_RELAY_KEY
   pnpm run deploy
   ```

5. 记下 Wrangler 返回的 HTTPS 地址。也可以绑定自己的域名。只允许自定义域名时，应将 `workers_dev` 改为 `false` 并配置自定义域名路由。需要受信任的 TLS 证书和 WebSocket 支持，请勿设置登录跳转或记录请求头和完整路径的日志规则。

密钥只应保存在密码管理器和 Cloudflare 的加密机密配置中。不要写进源码、配置文件、命令参数、网址或日志。查看 [Cloudflare 计费说明](https://developers.cloudflare.com/durable-objects/platform/pricing/) 并按需设置用量提醒。限流不能保证费用上限。

## 配对和接收审批

1. 在官网直装版 Mac 上打开 **设置 → AI 值守 → 更改 → 自建 Cloudflare Worker**。粘贴中继地址，例如 `https://relay.example.workers.dev`。不加路径、查询参数或账号。输入与上面相同的中继密钥。Mac 用它为两端分别签发凭证，配对后不保存中继主密钥。
2. 需要锁屏提醒时，在 Mac 勾选 **通过 iCloud 发送审批提醒**。默认关闭。关闭后无需 iCloud，iPhone 必须打开值守页面才能接收更新。
3. 单击 **验证并显示二维码**。iPhone 直接扫描 Mac 屏幕，确认显示的中继地址一致，再核对两端的八位数字。任何不一致都应取消。不要分享二维码或截图。
4. 两端登录同一 iCloud 账号后，可在 iPhone 的已配对设备区域选择 **开启值守通知**。无需启用保险库同步。中继模式下，审批提醒和手动测试都只会向独立的 iCloud 私有记录写入随机信号。可在 iPhone 上选择 **检查通知设置**，锁屏后在 Mac 上选择 **发送测试通知**，再到手机确认是否收到。Worker 无需 Apple 推送证书，也收不到推送令牌。
5. 首次使用建议选用测试主机和短时授权。试一次拒绝，锁屏后再试一次审批。通知可能延迟或漏送。点通知只会打开审批页。确认当前主机、完整命令和截止时间，再验证身份。请求过期后不能执行。

无论是否收到通知，都可以点 iPhone **主机** 或 **设置** 页顶部的铃铛。验证身份后，**审批** 页向在线的 Mac 获取当前请求和最近 8 条审批结果。**刷新** 只查询最新状态，不会重发审批。过期记录不能再批准。选择 **概览** 即可返回派活和接管页面。

在 iPhone 关闭通知会取消订阅。若要让 Mac 停止发送信号，需要关闭配对时的提醒选项并重新配对。

## 维护和安全范围

- 切换中继、轮换密钥或设备丢失时，先在 Mac 结束值守并解除配对。轮换时重新执行 `pnpm exec wrangler secret put SERLINK_RELAY_KEY`，然后使用新密钥配对。已建立的连接可能暂时保留，不能只靠轮换中继密钥撤销手机授权。
- 连接失败时检查域名、时间同步、协议版本和密钥。旧的 Dart 中继请选 **其他 WSS 中继（v1）**。手机切换网络后，旧连接可能需要约 35 秒无活动才能被新认证连接替换。频繁重试可能触发一分钟的限流。
- 中继可以看到连接地址、角色、随机房间、配对时的公开信息、时间和流量大小。默认实现不保存消息正文。连接时间与计数会在约 25 小时后清理，调度可能延迟。运营方仍有能力阻断或延迟通信。消息由设备端加密，审批由 iPhone 签名，Mac 会校验当前请求和有效期。中继凭证本身不能批准命令。
- 详细协议、流量限制和本机验证方法见 [英文说明](README.md)。
