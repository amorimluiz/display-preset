# display-preset

CLI em PowerShell para alternar **resolução, taxa de atualização e scaling** do monitor principal no Windows, pensada para um setup **LG UltraGear 3440×1440 21:9** com NVIDIA.

O comando é `display`. Cada preset é uma combinação de resolução, refresh e `NV_SCALING`:

| Comando | Resolução | Scaling | Uso |
|---|---|---|---|
| `display fhd` | 1920×1080 @ 160 Hz | GPU Aspect Ratio | Desktop 16:9 com barras; FPS |
| `display qhd` | 2560×1440 @ 160 Hz | GPU Aspect Ratio | Desktop 16:9 com barras; mais nítido |
| `display cs` | 1440×1080 @ 160 Hz | GPU Full-screen | CS 4:3 esticado até 16:9; FPS |
| `display cs1440` | 1920×1440 @ 160 Hz | GPU Full-screen | CS 4:3 esticado até 16:9; mais nítido |
| `display uw` | 3440×1440 @ 100 Hz | GPU Aspect Ratio | Ultrawide nativo |

Os presets `cs` e `cs1440` usam timing de saída 16:9 (1920×1080 e 2560×1440, respectivamente). Assim, o 4:3 é esticado **apenas até 16:9**; o monitor, em `Aspect Ratio/Original`, mostra esse 16:9 centralizado com barras nas laterais do ultrawide.

## Requisitos

- Windows 10/11 com Windows PowerShell 5.1.
- GPU e driver NVIDIA com `nvapi64.dll`.
- Modos customizados salvos no driver NVIDIA (o script enumera; não inventa timing):
  - `1920×1080 @ 160 Hz` com timing de saída `3440×1440 @ 160 Hz` → `fhd`
  - `2560×1440 @ 160 Hz` com timing de saída `3440×1440 @ 160 Hz` → `qhd`
  - `1440×1080 @ 160 Hz` com timing de saída `1920×1080 @ 160 Hz` → `cs`
  - `1920×1440 @ 160 Hz` com timing de saída `2560×1440 @ 160 Hz` → `cs1440`
- OSD do monitor em **Aspect Ratio/Original** (não `Full Wide`) para os modos CS mostrarem as barras.

Os modos customizados podem ser criados no NVIDIA Control Panel em **Display → Change resolution → Customize**. O driver precisa aceitar o teste; o script não força timing fora do que já está salvo.

## Instalação

Clone o repositório:

```powershell
git clone git@github.com:amorimluiz/display-preset.git C:\Users\amori\projects\display-preset
```

Crie o link de instalação. Um **junction** funciona sem privilégios de administrador:

```powershell
New-Item -ItemType Junction -Path C:\Scripts\Display -Target C:\Users\amori\projects\display-preset
```

Se preferir um symlink de verdade (requer Developer Mode ou elevação):

```powershell
New-Item -ItemType SymbolicLink -Path C:\Scripts\Display -Target C:\Users\amori\projects\display-preset
```

Adicione a função ao `$PROFILE`:

```powershell
function display {
    & 'C:\Scripts\Display\display.ps1' @args
}
```

Abra um novo PowerShell e teste:

```powershell
display help
```

## Uso

```powershell
display fhd
# [OK] Resolucao alterada para 1920x1080 @ 160 Hz.
# Desktop: 16:9 centralizado com barras laterais.
# Scaling: GPU Aspect Ratio

display cs
# [OK] Resolucao alterada para 1440x1080 @ 160 Hz.
# CS: 4:3 esticado ate 16:9. O monitor deve estar em Aspect Ratio/Original.
# Scaling: GPU Full-screen

display qhd
display cs1440
display uw
```

Sem argumentos, com `help`, `-h`, `--help` ou `?`, o comando mostra a ajuda, o modo atual e os modos customizados encontrados.

## Como funciona

- **Modo padrão (`uw`)**: usa `ChangeDisplaySettingsEx` com `CDS_TEST` antes de aplicar e verifica o modo depois.
- **Modos customizados (`fhd`, `qhd`, `cs`, `cs1440`)**: usa NVAPI (`NvAPI_DISP_EnumCustomDisplay`, `NvAPI_DISP_TryCustomDisplay`, `NvAPI_DISP_SaveCustomDisplay`) para aplicar o modo já salvo no driver e confirmar resolução/refresh.
- **Scaling**: usa NVAPI (`NvAPI_DISP_GetDisplayConfig`/`SetDisplayConfig`) com `NV_SCALING`:
  - `2` = GPU Full-screen
  - `5` = GPU Aspect Ratio
- Se a aplicação ou a verificação falhar, o script tenta reverter para o modo/scaling anteriores.

## Observações importantes

- **`display cs` e `display cs1440` mudam o scaling global para GPU Full-screen**. Enquanto um deles estiver ativo, o desktop também fica esticado; o jogo cobre a tela. Rode `display fhd`, `display qhd` ou `display uw` para voltar ao Aspect Ratio.
- O scaling é uma configuração global da NVIDIA; não existe scaling por jogo no driver. O fluxo é trocar o preset antes/depois do jogo.
- O script não grava a resolução ativa como padrão do Windows. O modo customizado e o scaling ficam salvos no driver NVIDIA, mas a resolução de boot não é alterada.
- Atualizações de driver podem remover modos customizados; recrie-os no NVIDIA Control Panel se o script informar que não foram encontrados.
- Não requer administrador para alternar os presets.

## Estrutura

```
display-preset/
  display.ps1          # CLI
  README.md
  LICENSE
  tests/
    display.Tests.ps1  # testes Pester das funções puras
```

## Validação

- Testes unitários: `Invoke-Pester` com Pester 3.4 (30 testes).
- Testado no Windows 11, PowerShell 5.1, NVIDIA RTX 3050 Laptop, LG UltraGear 3440×1440.
- Presets validados: `fhd`, `qhd`, `cs`, `cs1440`, `uw`; scaling 2/5 lido de volta do driver.

## Limitações

- Depende de driver NVIDIA/NVAPI; não funciona com AMD/Intel.
- Depende dos modos customizados existirem no driver.
- A geometria final dos modos CS depende do OSD do monitor estar em Aspect Ratio/Original.
- Se o link/cabo não suportar o timing, o driver recusa e o script não altera nada.

## Licença

MIT. Consulte `LICENSE`.
