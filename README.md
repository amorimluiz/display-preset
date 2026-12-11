# display-preset

CLI em PowerShell para alternar entre dois presets de display no Windows, pensada para um setup **LG UltraGear 3440×1440 21:9** com NVIDIA:

| Comando | Resolução | Scaling | Uso |
|---|---|---|---|
| `display wqhd` | 2560×1440 @ 160 Hz | GPU Aspect Ratio | Desktop 16:9 com barras; base para CS2 em Fullscreen Windowed |
| `display uw` | 3440×1440 @ 100 Hz | GPU Aspect Ratio | Ultrawide nativo |
| `display help` | — | — | Mostra estado e instruções |

## Como jogar CS2 4:3 esticado até 16:9

O método que funciona é **Fullscreen Windowed**, com o desktop em 16:9 e scaling Aspect Ratio:

1. No PowerShell:

   ```powershell
   display wqhd
   ```

   Isso deixa o Windows em **2560×1440 @ 160 Hz** com GPU Aspect Ratio. O desktop fica 16:9 centralizado, com barras laterais.

2. No OSD do monitor, mantenha **Aspect Ratio/Original** (não `Full Wide`).

3. No CS2, em **Settings → Video**:
   - **Display Mode:** `Fullscreen Windowed`
   - **Aspect Ratio:** `Normal 4:3`
   - **Resolution:** `1280x960`, `1440x1080` ou `1920x1440`
   - **Refresh Rate:** `160 Hz`

4. Resultado: o CS2 estica o 4:3 dentro da janela 16:9, e o restante do ultrawide fica preto — 4:3 esticado até 16:9, com barras.

5. Ao terminar:

   ```powershell
   display uw
   ```

   Volta ao ultrawide nativo em 100 Hz.

> O Fullscreen Windowed adiciona algum input lag em relação ao exclusive fullscreen. É o trade-off desse método.

## Requisitos

- Windows 10/11 com Windows PowerShell 5.1.
- GPU e driver NVIDIA com `nvapi64.dll`.
- Modo customizado salvo no driver NVIDIA:
  - **2560×1440 @ 160 Hz** com timing de saída **3440×1440 @ 160 Hz** → usado pelo `wqhd`.
- O modo customizado pode ser criado no NVIDIA Control Panel em **Display → Change resolution → Customize**. O script enumera o driver; não inventa timing.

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
display wqhd
# [OK] Resolucao alterada para 2560x1440 @ 160 Hz.
# Desktop 16:9 com barras. No CS2: Fullscreen Windowed + resolucao 4:3.
# Scaling: GPU Aspect Ratio

display uw
# [OK] Resolucao alterada para 3440x1440 @ 100 Hz.
# Ultrawide nativo em 100 Hz.
# Scaling: GPU Aspect Ratio
```

Sem argumentos, com `help`, `-h`, `--help` ou `?`, o comando mostra a ajuda, o modo atual e os modos customizados encontrados.

## Como funciona

- **`wqhd`**: aplica o modo customizado 2560×1440@160 via NVAPI (`NvAPI_DISP_EnumCustomDisplay`, `NvAPI_DISP_TryCustomDisplay`, `NvAPI_DISP_SaveCustomDisplay`) e confirma resolução/refresh.
- **`uw`**: usa `ChangeDisplaySettingsEx` com `CDS_TEST` antes de aplicar e verifica o modo depois.
- **Scaling**: usa NVAPI (`NvAPI_DISP_GetDisplayConfig`/`SetDisplayConfig`) com `NV_SCALING = 5` (GPU Aspect Ratio).
- Se a aplicação ou a verificação falhar, o script tenta reverter para o modo/scaling anteriores.

## Observações importantes

- O `wqhd` mantém **GPU Aspect Ratio**. O stretch do CS2 acontece dentro da janela 16:9 do Fullscreen Windowed.
- O desktop em `wqhd` tem 2560×1440 com barras laterais; o CS2 cobre a tela inteira durante o jogo.
- O script não grava a resolução ativa como padrão do Windows.
- Atualizações de driver podem remover o modo customizado; recrie-o no NVIDIA Control Panel se o script informar que não encontrou.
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

- Testes unitários com Pester 3.4 (23 testes).
- Testado no Windows 11, PowerShell 5.1, NVIDIA RTX 3050 Laptop, LG UltraGear 3440×1440.
- Presets validados: `wqhd` (2560×1440@160) e `uw` (3440×1440@100); scaling 5 lido de volta do driver.

## Limitações

- Depende de driver NVIDIA/NVAPI; não funciona com AMD/Intel.
- Depende do modo customizado 2560×1440@160 existir no driver.
- Fullscreen Windowed adiciona input lag em relação ao exclusive fullscreen.
- Se o link/cabo não suportar o timing, o driver recusa e o script não altera nada.

## Licença

MIT. Consulte `LICENSE`.
