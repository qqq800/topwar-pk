# 口袋助手 iOS —— 零成本上手机全流程

**目标**：不花钱、不买 Mac、不买开发者账号，把 App 装到你自己的 iPhone 上。

**总共要做的 4 件事**：

```
① 把工程传到 GitHub（免费）
② GitHub 自动编译出 ipa（免费，用它的 macOS 机器）
③ 下载 ipa，用 SideStore 装到手机（免费 Apple ID）
④ 每 7 天自动续签（免费）
```

---

## 一、准备（10 分钟）

| 需要 | 怎么来 |
|---|---|
| GitHub 账号 | github.com 免费注册 |
| 电脑（Windows 就行） | 已有 |
| iPhone + 数据线 | 已有 |
| 免费 Apple ID | 你平时登 App Store 那个就行 |

> 不需要开发经验，下面每一步都是照抄。

---

## 二、第 ① 步：把工程传到 GitHub

**1. 在 GitHub 上新建仓库**
- 打开 https://github.com/new
- Repository name：`topwar-pk`
- 选 **Private**（私有，别人看不到）
- 点 Create repository

**2. 上传文件（用网页就行，不用装 git）**
- 进到刚建的仓库，点 **uploading an existing file**
- 把 `D:\topwar_ios_pk` 里的**全部内容**拖进去（注意是整个文件夹的内容，不是文件夹本身）

要保证上传后的结构是这样（重要）：
```
topwar-pk/
├─ .github/workflows/build-ios.yml
└─ TopWarPK/
   ├─ TopWarPK.xcodeproj/project.pbxproj
   ├─ TopWarPK.xcodeproj/xcshareddata/xcschemes/TopWarPK.xcscheme
   └─ TopWarPK/
      ├─ TopWarPKApp.swift
      ├─ PKEngine.swift
      ├─ PKPanelView.swift
      ├─ PKResources.swift
      ├─ Info.plist
      └─ Resources/hook.js
```

> ⚠️ 网页上传**可能会漏掉 `.github` 这种点开头的文件夹**。
> 如果传完发现没有 `.github` 目录，改用下面「用 GitHub Desktop」的方式。

**（推荐）用 GitHub Desktop 传，最稳**
1. 下载 https://desktop.github.com/
2. 安装后登录你的 GitHub 账号
3. File → Add local repository → 选 `D:\topwar_ios_pk`
4. 提示不是仓库时，点 **create a repository**
5. 点右上 **Publish repository**，把 Private 勾上

---

## 三、第 ② 步：让它自动编译

**1. 触发编译**
- 到 GitHub 仓库页面 → 顶部 **Actions** 标签
- 左边选 **Build iOS IPA** → 右边点 **Run workflow** → 绿色按钮
- 等 3~8 分钟

**2. 下载 ipa**
- 编译完（绿勾）→ 点进去 → 页面底部 **Artifacts**
- 下载 `TopWarPK-ipa.zip`，解压得到 `TopWarPK-unsigned.ipa`

**3. 如果编译失败**
- 点进失败的运行 → 展开红色那一步 → 把日志发我
- 我照着修（大概率是 Swift 版本或文件路径的小问题）

> 免费额度：GitHub 私有仓库每月 2000 分钟 macOS。
> 一次编译约 5 分钟 → **每月能编 400 次**，绝对够用。

---

## 四、第 ③ 步：装进 iPhone（SideStore）

**为什么用 SideStore 而不是 AltStore？**
SideStore 装好后**不用连电脑**，手机上点一下就能续签。

### 准备（这一步需要电脑配合一次）

1. **电脑上装 iTunes**（微软商店版就行）和 **iCloud**（Windows 版）
2. **装 AltServer**（SideStore 的安装器）
   - 下载：https://altstore.io/
3. **手机上开开发者模式**
   - 设置 → 隐私与安全性 → 开发者模式 → 打开 → 重启手机

### 安装 SideStore

4. 手机连电脑，信任这台电脑
5. 电脑上运行 AltServer → 托盘图标 → **Install Mail Plugin** → 允许
6. 再点托盘图标 → **Install SideStore** → 选你的 iPhone
7. 手机上 设置 → 通用 → VPN与设备管理 → 信任你的 Apple ID
8. 打开 SideStore → 它会引导你做一次 **Pairing**
   - 跟着它点，需要输入 Apple ID 密码（只在本机，不上传）

### 装我们的 App

9. SideStore 里 → **My Apps** → 左上 **+** → 选 `TopWarPK-unsigned.ipa`
10. 等它签好装完 → 桌面上出现「口袋助手」
11. 打开 → 绿点 = 注入成功

> 第一次装上后，**7 天内**要在 SideStore 里点一次 Refresh 续签。

---

## 五、第 ④ 步：自动续签

SideStore 设置里打开 **Background Refresh**：

1. SideStore → Settings → 打开 **Enable Background Refresh**
2. 打开 **Auto Refresh**（有的版本叫 Refresh on Background）
3. 确认手机「设置 → SideStore → 后台 App 刷新」是开的

之后它会自己按 7 天周期续签，**不用你管**。

**万一过期闪退了怎么办？**
→ 打开 SideStore → My Apps → 点 App 右边的 Refresh
→ **数据不会丢**（只要还是同一个 Apple ID）

---

## 六、验证成功

打开 App 后：

| 看到什么 | 说明 |
|---|---|
| 右上角绿色圆点 | ✅ 注入成功 |
| 灰色圆点 | ⚠️ 还在等待游戏加载 |
| 点圆点 → 面板里 `hasHelper: true` | ✅ 助手已就绪 |
| 面板 → 列出已加载模块 → 几十个模块 | ✅ 功能全在 |
| 游戏画面里出现助手菜单 | ✅ 完成 |

---

## 七、常见问题

**Q：为什么要 7 天续签，不是永久的？**
免费的 Apple ID 只能签发 7 天的证书，这是苹果的限制，不是我们的。

**Q：续签会丢数据吗？**
不会。只是换签名，App 和数据都在原地。**但必须用同一个 Apple ID。**

**Q：安全吗？会不会封号？**
App 在你自己的手机上，注入只作用于游戏网页，不碰你的账号密码。
游戏本身的风险跟你在电脑上用扩展是一样的。

**Q：我想发给别人用怎么办？**
两条路：
- 让对方用自己的 Apple ID 自签（各装各的，零成本）
- 买 688 元/年的开发者账号，可装 100 台设备一起用

**Q：以后改了 inject.js 怎么办？**
1. 把新的 js 拷到 `D:\topwar_extension_notes`（或原来的目录）
2. 跑 `node pack.cjs` 重新生成 `PKResources.swift`
3. 在 GitHub 上重新点一次 Run workflow
4. 下载新 ipa → SideStore 里覆盖安装（数据保留）

---

## 八、文件清单

```
D:\topwar_ios_pk\
├─ README.md                      ← 本文件
├─ hook.js                        ← 注入器（改逻辑改这里）
├─ pack.cjs                       ← 资源打包（js → Swift）
├─ .github/workflows/build-ios.yml ← 云编译配置
└─ TopWarPK/
   ├─ TopWarPK.xcodeproj/         ← Xcode 工程（已生成，双击可开）
   └─ TopWarPK/
      ├─ TopWarPKApp.swift        ← 入口
      ├─ PKEngine.swift           ← WKWebView + 注入
      ├─ PKPanelView.swift        ← 原生调试面板
      ├─ PKResources.swift        ← 自动生成，别手改
      ├─ Info.plist               ← 允许 http / 横屏
      └─ Resources/hook.js        ← 注入器副本
```
