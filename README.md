# AIKA kurulumu

Bu depoda yalnız AIKA kapalı betasının kurulum betikleri var. Program ve kaynak kodu burada değil. Kurmak için davet kodu gerekir; kodu sizi davet eden kişi verir.

**Windows** (PowerShell):

```powershell
irm https://raw.githubusercontent.com/aika-cli/kurulum/main/kur.ps1 | iex
```

**Linux (x86_64) ve macOS (Apple çipli)** (Terminal):

```sh
curl -fsSL https://raw.githubusercontent.com/aika-cli/kurulum/main/kur.sh | sh
```

Betik davet kodunu sorar (ekranda görünmez), son sürümü indirir, SHA-256 özetini denetler, AIKA'yı kullanıcı klasörünüze kurar ve kodu bilgisayarınızın anahtar deposuna kaydeder. Sonra yeni bir terminal açıp `aika` yazarsınız. Güncellemek için `aika güncelle`.

---

# Installing AIKA

This repository holds only the install scripts of AIKA's closed beta. The program and its source are not here. Installing needs an invitation code; the person who invited you gives it.

Windows (PowerShell): `irm https://raw.githubusercontent.com/aika-cli/kurulum/main/kur.ps1 | iex`

Linux (x86_64) and macOS (Apple silicon) (Terminal): `curl -fsSL https://raw.githubusercontent.com/aika-cli/kurulum/main/kur.sh | sh`

The script asks for the invitation code (it is not shown), downloads the latest release, checks its SHA-256 digest, installs AIKA in your user folder and keeps the code in your computer's credential store. Then open a new terminal and type `aika`. To update: `aika update`.
