# claudeoffice for Windows 10 and 11. Double-click claudeoffice-install.cmd, or in PowerShell:
#   irm https://raw.githubusercontent.com/eoqferraz/claudeoffice/main/windows/install.ps1 | iex
# It makes a small Linux of its own (Debian, through WSL, the Linux that comes with Windows), puts the office inside it
# and an icon on the desktop. The wall that keeps each room apart needs Linux; the person never sees it.
$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'
$Distro = 'claudeoffice'
$Dir = Join-Path $env:LOCALAPPDATA 'claudeoffice'
$Lang = (Get-Culture).TwoLetterISOLanguageName
function S($en, $pt, $es) { if ($Lang -eq 'pt') { $pt } elseif ($Lang -eq 'es') { $es } else { $en } }
function Say($en, $pt, $es) { Write-Host ''; Write-Host (S $en $pt $es) -ForegroundColor Cyan }
function Fail($en, $pt, $es) {
  Write-Host ''; Write-Host (S $en $pt $es) -ForegroundColor Yellow
  Write-Host (S 'If it goes on, write to gui.ferraz2@gmail.com.' 'Se continuar, escreva para gui.ferraz2@gmail.com.' 'Si sigue, escribe a gui.ferraz2@gmail.com.')
  Read-Host (S 'Press Enter to close' 'Aperte Enter para fechar' 'Pulsa Enter para cerrar') | Out-Null; exit 1
}
function Wsl { & wsl.exe @args; if ($LASTEXITCODE) { throw "wsl -> $LASTEXITCODE" } }   # arguments without double quotes: Windows PowerShell 5.1 would drop them
New-Item -ItemType Directory -Force $Dir | Out-Null

Say 'Preparing the office. It takes a few minutes; keep this window open.' 'Preparando o escritório. Leva alguns minutos; deixe esta janela aberta.' 'Preparando la oficina. Tarda unos minutos; deja esta ventana abierta.'
$Mark = Join-Path $Dir 'restart-pending'
$Again = "powershell.exe -NoProfile -ExecutionPolicy Bypass -Command `"for(`$i=0;`$i -lt 30;`$i++){try{`$s=irm https://raw.githubusercontent.com/eoqferraz/claudeoffice/main/windows/install.ps1;break}catch{sleep 5}}; iex `$s`""

# 1. Windows' own Linux. The first time it needs administrator permission and a restart; after the restart this continues by itself.
if ((Test-Path $Mark) -and (Get-CimInstance Win32_OperatingSystem).LastBootUpTime -lt (Get-Item $Mark).LastWriteTime) {
  Fail 'Windows still needs to restart. Restart it; this goes on by itself after.' 'O Windows ainda precisa reiniciar. Reinicie; depois isto continua sozinho.' 'Windows todavía necesita reiniciarse. Reinícialo; después esto sigue solo.'
}
Remove-Item $Mark -ErrorAction SilentlyContinue
cmd.exe /c 'wsl.exe --status >nul 2>&1'
if ($LASTEXITCODE) {
  Say 'Windows will ask for permission to turn on its Linux: click Yes.' 'O Windows vai pedir permissão para ligar o Linux dele: clique em Sim.' 'Windows pedirá permiso para activar su Linux: haz clic en Sí.'
  try { $p = Start-Process wsl.exe -Verb RunAs -Wait -PassThru -ArgumentList '--install', '--no-distribution' }   # only this needs administrator
  catch { Fail 'Permission was not given, so nothing changed.' 'A permissão não foi dada, então nada mudou.' 'No se dio el permiso, así que nada cambió.' }
  if ($p.ExitCode -notin 0, 3010) { Fail 'Windows could not turn on its Linux. Check the internet and that Windows is up to date.' 'O Windows não conseguiu ligar o Linux dele. Confira a internet e se o Windows está atualizado.' 'Windows no pudo activar su Linux. Revisa internet y que Windows esté actualizado.' }
  New-Item -ItemType File -Force $Mark | Out-Null
  New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce' -Name 'claudeoffice' -Force -Value $Again | Out-Null
  Say 'Windows needs to restart once. After it starts again, this window comes back and goes on by itself.' 'O Windows precisa reiniciar uma vez. Depois que ele voltar, esta janela abre de novo e continua sozinha.' 'Windows necesita reiniciarse una vez. Cuando vuelva, esta ventana se abre de nuevo y sigue sola.'
  if ((Read-Host (S 'Restart now? [Y/n]' 'Reiniciar agora? [S/n]' '¿Reiniciar ahora? [S/n]')) -notmatch '^[nN]') { Restart-Computer -Force }
  exit 0
}

# 2. The office's own small Linux: official Debian, about 30 MB to download. No account to create.
$have = (& wsl.exe -l -q) -replace "`0", '' | Where-Object { $_.Trim() -eq $Distro }
if (-not $have) {
  Say 'Downloading a small Linux for the office...' 'Baixando um Linux pequeno para o escritório...' 'Descargando un Linux pequeño para la oficina...'
  $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'dist-arm64v8' } else { 'dist-amd64' }
  $gz = Join-Path $Dir 'rootfs.tar.gz'; $tar = Join-Path $Dir 'rootfs.tar'
  $ProgressPreference = 'SilentlyContinue'
  $base = "https://raw.githubusercontent.com/debuerreotype/docker-debian-artifacts/$arch/trixie/slim/oci/blobs"
  try {
    $want = ((Invoke-RestMethod -UseBasicParsing "$base/image-manifest.json").layers[0].digest -replace '^sha256:', '').ToLower()
    Invoke-WebRequest -UseBasicParsing -OutFile $gz "$base/rootfs.tar.gz"
  } catch { Fail 'Linux could not be downloaded. Check the internet and open the installer again.' 'Não deu para baixar o Linux. Confira a internet e abra o instalador de novo.' 'No se pudo descargar Linux. Revisa internet y abre el instalador otra vez.' }
  if ((Get-FileHash $gz -Algorithm SHA256).Hash.ToLower() -ne $want) { Remove-Item $gz; Fail 'The download came damaged. Open the installer again.' 'O download veio com defeito. Abra o instalador de novo.' 'La descarga llegó dañada. Abre el instalador otra vez.' }   # whole, as Debian published it
  $in = [IO.File]::OpenRead($gz); $out = [IO.File]::Create($tar)
  try { $z = New-Object IO.Compression.GZipStream($in, [IO.Compression.CompressionMode]::Decompress); $z.CopyTo($out) } finally { $out.Close(); $in.Close() }
  & wsl.exe --import $Distro (Join-Path $Dir 'linux') $tar --version 2
  $code = $LASTEXITCODE; Remove-Item $gz, $tar -ErrorAction SilentlyContinue
  if ($code) { Fail 'Windows could not start Linux. Restart Windows and open the installer again. If it happens again, virtualization may be off in this computer''s settings (BIOS).' 'O Windows não conseguiu ligar o Linux. Reinicie o Windows e abra o instalador de novo. Se acontecer de novo, a virtualização pode estar desligada nas configurações do computador (BIOS).' 'Windows no pudo iniciar Linux. Reinicia Windows y abre el instalador otra vez. Si vuelve a pasar, la virtualización puede estar apagada en la configuración del ordenador (BIOS).' }
}

# 3. What the office needs, a user of its own (the rooms never run as administrator) and three small commands. The script goes packed: no quoting can break it.
Say 'Installing what the office needs...' 'Instalando o que o escritório precisa...' 'Instalando lo que la oficina necesita...'
try { Wsl -d $Distro -u root -e sh -c 'echo c2V0IC1lCmV4cG9ydCBERUJJQU5fRlJPTlRFTkQ9bm9uaW50ZXJhY3RpdmUKYXB0LWdldCB1cGRhdGUgLXEKYXB0LWdldCBpbnN0YWxsIC15IC1xIC0tbm8taW5zdGFsbC1yZWNvbW1lbmRzIHB5dGhvbjMgdG11eCBnaXQgYnViYmxld3JhcCBjYS1jZXJ0aWZpY2F0ZXMgY3VybCBic2R1dGlscyBwcm9jcHMgaXByb3V0ZTIKaWQgb2ZmaWNlID4vZGV2L251bGwgMj4mMSB8fCB1c2VyYWRkIC1tIC1zIC9iaW4vYmFzaCBvZmZpY2UKcHJpbnRmICdbdXNlcl1cbmRlZmF1bHQ9b2ZmaWNlXG5bYm9vdF1cbnN5c3RlbWQ9ZmFsc2VcbicgPiAvZXRjL3dzbC5jb25mCmNhdCA+IC91c3IvbG9jYWwvYmluL3dpbm9wZW4gPDwnRU9GJwojIS9iaW4vc2gKIyBvcGVucyBhIGxpbmsgaW4gdGhlIGJyb3dzZXIgb2YgV2luZG93czogb25seSBwbGFpbiB3ZWIgYWRkcmVzc2VzCmNhc2UgJDEgaW4gaHR0cDovLyp8aHR0cHM6Ly8qKSA7OyAqKSBleGl0IDE7OyBlc2FjCmNhc2UgJDEgaW4gKlshQS1aYS16MC05Ll9+Oi8/I0AhJT0rLFwmLV0qKSBleGl0IDE7OyBlc2FjCmV4ZWMgL21udC9jL1dpbmRvd3MvU3lzdGVtMzIvV2luZG93c1Bvd2VyU2hlbGwvdjEuMC9wb3dlcnNoZWxsLmV4ZSAtTm9Qcm9maWxlIC1Ob25JbnRlcmFjdGl2ZSAtQ29tbWFuZCAiU3RhcnQtUHJvY2VzcyAnJDEnIgpFT0YKY2F0ID4gL3Vzci9sb2NhbC9iaW4vY2xhdWRlb2ZmaWNlLWdldCA8PCdFT0YnCiMhL2Jpbi9zaAojIGdldHMgb3IgdXBkYXRlcyB0aGUgb2ZmaWNlLCB0aGVuIGluc3RhbGxzIGl0OyBDbGF1ZGUncyBzaWduLWluIG9wZW5zIGluIHRoZSBicm93c2VyIG9mIFdpbmRvd3MKY2QgIiRIT01FIiB8fCBleGl0IDEKaWYgWyAtZCBjbGF1ZGVvZmZpY2UvLmdpdCBdOyB0aGVuIGdpdCAtQyBjbGF1ZGVvZmZpY2UgcHVsbCAtcSAtLWZmLW9ubHk7IGVsc2UgZ2l0IGNsb25lIC1xIC0tZGVwdGggMSBodHRwczovL2dpdGh1Yi5jb20vZW9xZmVycmF6L2NsYXVkZW9mZmljZTsgZmkgfHwgZXhpdCAxCmNkIGNsYXVkZW9mZmljZSAmJiBleGVjIC4vaW5zdGFsbC5zaCAtLXllcyAtLW5vLXN0YXJ0CkVPRgpjYXQgPiAvdXNyL2xvY2FsL2Jpbi9jbGF1ZGVvZmZpY2UtcnVuIDw8J0VPRicKIyEvYmluL3NoCiMgdGhlIFdpbmRvd3MgaWNvbjogc3RhcnRzIHRoZSBvZmZpY2UgYW5kIGtlZXBzIHRoaXMgTGludXggcnVubmluZyB3aGlsZSBpdCBpcyBvbgpjZCAiJEhPTUUvY2xhdWRlb2ZmaWNlIiB8fCBleGl0IDEKLi9zdGFydC5zaCAiJEAiIHx8IGV4aXQgMQpleGVjIHRhaWwgLS1waWQ9IiQoY2F0ICIkSE9NRS8uY2xhdWRlb2ZmaWNlL3NlcnZlci5waWQiKSIgLWYgL2Rldi9udWxsCkVPRgpjaG1vZCA3NTUgL3Vzci9sb2NhbC9iaW4vd2lub3BlbiAvdXNyL2xvY2FsL2Jpbi9jbGF1ZGVvZmZpY2UtZ2V0IC91c3IvbG9jYWwvYmluL2NsYXVkZW9mZmljZS1ydW4KIyB0ZXJtaW5hbHMgaW4gdGhlIHBhZ2U6IHR0eWQgaXMgbm90IGluIHRoaXMgRGViaWFuIHlldDsgaXRzIG93biByZWxlYXNlLCBjaGVja2VkCmNhc2UgJCh1bmFtZSAtbSkgaW4geDg2XzY0KSBhPXg4Nl82NCBoPThhMjE3Yzk2OGFiYTE3MmUwZGJmM2YzNDQ0NzIxOGRjMDE1YmM0ZDVlNTliZjUxZGIyZjJjZDEyYjdiZTRmNTU7OyBhYXJjaDY0KSBhPWFhcmNoNjQgaD1iMzhhY2FkZDg5ZDFkMzk2YTBmNTY0OWFhNTJjNTM5ZWRiYWQwN2Y0YmM3MzQ4YjI3YjRmNGI3MjE5ZGQ0MTY1OzsgKikgYT07OyBlc2FjCmlmIFsgLW4gIiRhIiBdICYmIFsgISAteCAvdXNyL2xvY2FsL2Jpbi90dHlkIF07IHRoZW4KICBjdXJsIC1mc1NMIC1vIC90bXAvdHR5ZCAiaHR0cHM6Ly9naXRodWIuY29tL3RzbDA5MjIvdHR5ZC9yZWxlYXNlcy9kb3dubG9hZC8xLjcuNy90dHlkLiRhIiAmJiBlY2hvICIkaCAgL3RtcC90dHlkIiB8IHNoYTI1NnN1bSAtYyAtID4vZGV2L251bGwgJiYgaW5zdGFsbCAtbSA3NTUgL3RtcC90dHlkIC91c3IvbG9jYWwvYmluL3R0eWQgfHwgdHJ1ZQogIHJtIC1mIC90bXAvdHR5ZApmaQo= | base64 -d | sh'; Wsl --terminate $Distro }
catch { Fail 'Something needed could not be installed. Check the internet and open the installer again.' 'Não deu para instalar algo necessário. Confira a internet e abra o instalador de novo.' 'No se pudo instalar algo necesario. Revisa internet y abre el instalador otra vez.' }

# 4. The office and Claude, as that user. Claude's sign-in opens in the browser.
$L = S 'en_US.UTF-8' 'pt_BR.UTF-8' 'es_ES.UTF-8'
Say 'Installing the office and Claude. Your browser will open for you to sign in to your Claude account.' 'Instalando o escritório e o Claude. O navegador vai abrir para você entrar na sua conta do Claude.' 'Instalando la oficina y Claude. Se abrirá el navegador para que entres en tu cuenta de Claude.'
try { Wsl -d $Distro -u office -e env LANG=$L LC_ALL=C.UTF-8 BROWSER=winopen claudeoffice-get }
catch { Fail 'The office could not be installed. Open the installer again to try.' 'Não deu para instalar o escritório. Abra o instalador de novo para tentar.' 'No se pudo instalar la oficina. Abre el instalador otra vez para intentarlo.' }

# 5. Icons: on the desktop, and at sign-in to Windows (without opening the browser). The hidden window keeps Linux running while the office is on.
$run = { param($open) "-NoProfile -WindowStyle Hidden -Command wsl.exe -d $Distro -u office -e env LANG=$L LC_ALL=C.UTF-8 BROWSER=winopen claudeoffice-run $open" }
$sh = New-Object -ComObject WScript.Shell
foreach ($i in @(@([Environment]::GetFolderPath('Desktop'), 'claudeoffice', 'open'), @([Environment]::GetFolderPath('Startup'), 'claudeoffice (start)', ''))) {
  $k = $sh.CreateShortcut((Join-Path $i[0] "$($i[1]).lnk")); $k.TargetPath = 'powershell.exe'; $k.Arguments = (& $run $i[2]); $k.WindowStyle = 7
  $k.IconLocation = "$env:SystemRoot\System32\imageres.dll,1"; $k.Description = 'claudeoffice'; $k.Save()
}
Say 'Done. The office is opening in your browser. From now on use the claudeoffice icon on the desktop.' 'Pronto. O escritório está abrindo no navegador. A partir de agora use o ícone claudeoffice na área de trabalho.' 'Listo. La oficina se está abriendo en el navegador. A partir de ahora usa el icono claudeoffice del escritorio.'
Start-Process powershell.exe -ArgumentList (& $run 'open') -WindowStyle Hidden
Start-Sleep 3
