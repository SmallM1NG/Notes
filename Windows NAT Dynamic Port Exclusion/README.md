# Windows：WinNAT 默认划走的端口让本机服务起不来

开了 Hyper-V、WSL 或需要虚拟交换机的功能后，Windows NAT（`winnat`）会在开机时从 TCP 动态端口范围里划走几段端口。这些口不是被哪个进程监听，而是被标成禁止绑定。

本机服务如果固定用其中某个口，启动时就会失败，报错类似：

```text
bind: An attempt was made to access a socket in a way forbidden by its access permissions.
```

`netstat` 里看不到占用这个口的进程。只重启 `winnat` 会重新抽一段，下次开机仍可能抽中同一个口。Windows 自带的动态端口范围是 `49152–65535`，本来碰不到常见的低位固定口。范围如果被改成从 `1024` 附近开始，这些口就容易被划进去。

## 1. 只读检查

普通 PowerShell。把 `端口` 换成起不来的那个口。

```powershell
netstat -ano | findstr ":端口"
netsh interface ipv4 show excludedportrange protocol=tcp
netsh int ipv4 show dynamicport tcp
Get-Service hns, vmcompute, winnat | Format-Table Name, Status, StartType -AutoSize
```

`netstat` 没有输出，排除表里有一段盖住这个口，同时 `hns`、`vmcompute`、`winnat` 在跑，就是这个情况。

## 2. 改回默认动态端口范围

先看第 1 步里 `show dynamicport` 的起点和数量。已经是 `49152` / `16384` 就不必再设一遍。排除段仍然盖住服务端口时，换一个不在排除段里的端口，或停掉暂时不用的 Hyper-V / WSL 网络后再查。起点低于 `49152`、并且盖住了服务端口时，再改。

**管理员** PowerShell。Windows 从 Vista 起，TCP 动态端口默认是 `49152–65535`：起点 `49152`，共 `16384` 个。IPv4 和 IPv6 一起改，再重启 WinNAT，让它按新范围重新划排除段。

```powershell
netsh int ipv4 set dynamicport tcp start=49152 num=16384
netsh int ipv6 set dynamicport tcp start=49152 num=16384
net stop winnat
net start winnat
netsh int ipv4 show dynamicport tcp
netsh interface ipv4 show excludedportrange protocol=tcp
```

改完后，排除段应落在 `49152` 以上，原来起不来的低位端口不再被盖住。设置会保留，重启后仍然有效。确认排除表之后，再启动之前失败的服务。
