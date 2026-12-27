# RTX Remix 整合包(Minecraft 26.3)

把 [RTX Remix for Minecraft 26.3](https://github.com/kazumasa200/rtx-remix-minecraft-26-3)、Fabric API 和 Flashback
裝好的非官方整合包。教學：<https://patyhank.net/blog/remix-lighting/>

## 下載

到 [Releases](https://github.com/patyhank/rtx-remix-pack/releases/latest)：

| 檔案 | 用途 |
|---|---|
| `RTX-Remix-26.3-Prism.zip` | Prism Launcher 匯入包 |
| `RTXRemixLauncher-windows-x64.zip` | 一鍵啟動器，不需要 Prism |
| `remix-lighting-examples.zip` | 文章裡的光影設定檔與燈光材質包 |

需要 Windows x64、GeForce RTX 顯示卡（驅動 616.92 以上）與 Minecraft: Java Edition 正版帳號。
第一次啟動約下載 730 MB。

## 裡面有什麼

這個 repo 不散布模組本體。`remix-setup.jar` 會在第一次啟動時從 Modrinth、GitHub 和 NVIDIA 的下載點取得檔案，
核對雜湊後安裝，版本鎖定在 `game/pack.lock.json`。

官方 jar 會換上 `game/rtxpatch` 的修正：Flashback 匯出不再重複影格、含水方塊表面的網點、玻璃與冰和水面邊緣的白縫、火焰與鐵鏈等鏤空貼圖的破圖、界伏盒側面的黑洞、設定頁的「自動亮度」「反射光累積」「輸入數值」與繁體中文。

Windows 10 載不了 NVIDIA 的 `rtxio.dll`（缺 Windows 11 的 IoRing 函式，會出現 `LOAD_LIBRARY_FAILURE`），`remix-setup.jar` 在
Windows 11 以前的系統會改裝含替代檔 `game/rtxpatch/windows10` 的 jar。尚未在 Windows 10 實機測過。
原始碼差異在 `game/rtxpatch/source.patch`，授權見 `game/rtxpatch/LICENSE`。

## 建置

需要 JDK 21 以上：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1
```

產物在 `dist/RTX-Remix-26.3-Prism.zip`。

非官方作品，與 Mojang、Microsoft、NVIDIA 無關。
