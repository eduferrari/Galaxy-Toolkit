# 🌌 Galaxy Toolkit

[![License: MIT](https://img.shields.io/badge/Licença-MIT-blue.svg)](LICENSE)
[![Bash](https://img.shields.io/badge/Shell-Bash-green.svg)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/Plataforma-Samsung%20Galaxy-blueviolet.svg)]()

Toolkit modular em Bash para gerenciamento de dispositivos Samsung Galaxy via ADB. Remova bloatware, otimize desempenho, faça backup, restaure pacotes e gere relatórios detalhados — tudo pelo terminal.

---

## ✨ Funcionalidades

| Funcionalidade | Descrição |
|----------------|-----------|
| **Detecção de Dispositivo** | Lê 20+ propriedades: modelo, versão Android/One UI, saúde da bateria, armazenamento, RAM, tela, CPU |
| **Análise** | Score de saúde (0–100), varredura de bloatware, pressão de memória/armazenamento, contagem de serviços ativos |
| **Debloat** | Remoção segura via `pm uninstall -k --user 0` — reversível, mantém dados. Modo completo ou interativo |
| **Otimização** | Reduz animações, limita processos em segundo plano, desativa AOD, limpa cache, desativa telemetria |
| **Backup** | Snapshots com timestamp: pacotes, configurações (system/secure/global), bateria, info do dispositivo |
| **Restauração** | Reinstala pacotes removidos anteriormente via `cmd package install-existing` |
| **Relatórios** | Gera relatórios em HTML (tema escuro), JSON e TXT com estado do dispositivo e resumo de ações |

## 📋 Requisitos

- **ADB** instalado e no `$PATH` (ou defina `ADB_PATH` em `config/settings.conf`)
- **Depuração USB** habilitada no dispositivo Samsung Galaxy
- Bash 4.0+
- Linux / macOS / WSL

## 🚀 Início Rápido

```bash
# Clone o repositório
git clone https://github.com/eduferrari/Galaxy-Toolkit.git
cd Galaxy-Toolkit

# Torne executável
chmod +x galaxy-toolkit.sh

# Conecte seu dispositivo Samsung via USB e execute
./galaxy-toolkit.sh
```

Ou use o instalador para acesso global:

```bash
chmod +x install.sh
./install.sh
galaxy-toolkit   # execute de qualquer diretório
```

## 📁 Estrutura do Projeto

```
galaxy-toolkit/
├── galaxy-toolkit.sh          # Ponto de entrada
├── install.sh / uninstall.sh  # Instalação/remoção global
├── VERSION                    # Versão semântica (1.0.0)
├── config/
│   ├── colors.conf            # Definições de cores do terminal
│   ├── settings.conf          # Caminho do ADB, diretórios, padrões
│   ├── packages-common.conf   # Lista de bloatware (todos os Samsung)
│   └── packages-sm-x205.conf  # Bloatware específico do modelo (Tab A9)
├── modules/
│   ├── logger.sh              # Logs diários
│   ├── utils.sh               # Helpers de impressão (print_ok, print_kv, etc.)
│   ├── adb.sh                 # Wrapper ADB (detecção, getprop, shell)
│   ├── device.sh              # Detecção de dispositivo (20+ propriedades)
│   ├── analyze.sh             # Análise de desempenho e score de saúde
│   ├── backup.sh              # Sistema de backup
│   ├── debloat.sh             # Remoção segura de pacotes
│   ├── optimize.sh            # Otimizações do sistema
│   ├── restore.sh             # Restauração de pacotes
│   ├── report.sh              # Relatórios HTML/TXT/JSON
│   └── menu.sh                # Menu interativo (TUI)
├── backups/                   # Snapshots de backup com timestamp
├── logs/                      # Arquivos de log diários
├── reports/                   # Relatórios gerados
└── tmp/                       # Arquivos temporários
```

## 🎮 Uso

O toolkit oferece um menu interativo:

```
  ╔══════════════════════════════════════╗
  ║       Samsung Galaxy Toolkit        ║
  ╚══════════════════════════════════════╝

  [1] Informações do Dispositivo
  [2] Analisar Dispositivo
  [3] Backup
  [4] Debloat
  [5] Otimizar
  [6] Restaurar
  [7] Gerar Relatório
  [0] Sair
```

### Debloat (Seguro)

Todas as remoções utilizam `pm uninstall -k --user 0`, que:
- Remove o app **apenas para o usuário atual** (não altera o sistema)
- **Mantém os dados** do app no disco
- É **totalmente reversível** pela opção Restaurar ou reset de fábrica

Um backup é **criado automaticamente** antes de cada operação de debloat.

### Adicionando Listas de Pacotes Personalizadas

Crie um arquivo em `config/` seguindo o padrão de nomenclatura:

```
config/packages-<modelo>.conf
```

Onde `<modelo>` é a saída em minúsculas de `adb shell getprop ro.product.model` (ex.: `sm-x205`, `sm-s928b`).

Formato — um pacote por linha, comentários com `#`:

```conf
# Extras da câmera Samsung
com.samsung.android.cameralite
com.samsung.android.cameramcfservice
```

## 📊 Relatórios

Os relatórios são salvos em `reports/` em três formatos:

- **HTML** — dashboard com tema escuro, score de saúde colorido, grid de informações e resumo de ações
- **JSON** — dados estruturados para automação ou integração com outras ferramentas
- **TXT** — formato texto alinhado para consulta rápida

## 🔒 Segurança

- Não requer root — todas as operações usam comandos ADB padrão de usuário
- Backup automático antes de debloat e otimização
- Todas as alterações são reversíveis
- Validação da marca Samsung com aviso para dispositivos não-Samsung
- Modo estrito do Bash (`set -euo pipefail`)

## 📄 Licença

[MIT](LICENSE) — use, modifique e compartilhe livremente.
