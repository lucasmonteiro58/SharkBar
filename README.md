<p align="center">
  <img src="docs/icon.png" width="160" alt="Ícone do SharkBar">
</p>

<h1 align="center">SharkBar</h1>

<p align="center">
  Controle o <b>Razer BlackShark V3 Pro</b> e o <b>Attack Shark X6</b> direto da barra de menu do macOS,<br>
  sem Razer Synapse e sem o app da Attack Shark (que nem existem para Mac).
</p>

<p align="center">
  <a href="../../releases/latest"><img src="https://img.shields.io/github/v/release/lucasmonteiro58/SharkBar?label=download&color=2ea44f" alt="Download"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-black?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-blue" alt="Universal">
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT">
</p>

---

## ✨ Destaques da 2.0

- **Interface nova**: popover com cartões por aparelho e janela com barra lateral (Aparelhos, Perfis, Automação, Bateria, Ajustes).
- **Perfis** (Jogo, Música, Reunião… ou os seus) com ANC, sidetone, slot de EQ, DPI e polling — aplicados com um clique.
- **Perfil por app**: troca sozinho quando um jogo ou o Zoom vem para a frente.
- **Atalhos globais** (padrão ⌃⌥A modo de áudio, ⌃⌥D DPI, ⌃⌥P perfil) e ações no **app Atalhos / Siri**.
- **Avisos** de bateria fraca e de carga completa, **histórico de bateria** com gráfico e estimativa de duração.
- **HUD na tela** ao trocar ANC, DPI, mute ou perfil.
- **Mute sincronizado**: a chave do fone também muta a entrada do Mac.
- **Biblioteca de EQ** com presets (FPS, Graves, Voz, Música, Cinema…), salvar, exportar e importar.
- **Botões do mouse** remapeáveis e **macros de teclado** (experimental).
- **Barra de menu configurável**: um símbolo por aparelho com a bateria embutida — anel com o ícone dentro, ícone que enche, pílula ou ícone + número; cores monocromáticas, pelo nível, por aparelho ou verde-água; 7 desenhos de fone e de mouse ou siglas; selos de carregando e mic mutado.

## ✨ O que faz

**Na barra de menu** — `🎧 84% ⚡ 🎙̸  🖱 100%`

O ícone mostra a bateria dos dois aparelhos e muda de acordo com o estado: ⚡ carregando,
🎙̸ microfone mutado, **BT** quando ligado por Bluetooth, e esmaecido quando desligado.
Um clique abre um painel com os controles rápidos.

### 🎧 Razer BlackShark V3 Pro
| | |
|---|---|
| 🔋 Bateria e carregamento | leitura ao vivo pelo dongle |
| 🔇 Cancelamento de ruído | Desligado · ANC · Ambiente, intensidade 1–10 |
| 🗣️ Sidetone | 0–100 |
| 🎚️ Equalizador do fone | 6 slots × 10 bandas (−12 a +12 dB), escolha do slot ativo |
| 🎙️ Microfone | presets e EQ de 10 bandas, aviso de mute |
| ⏻ Desligamento automático | nunca, 5, 15, 30, 45 ou 60 min |

### 🖱️ Attack Shark X6
| | |
|---|---|
| 🔋 Bateria | pelo heartbeat do dongle |
| 🎯 DPI | até 6 estágios (50–26 000), cor de cada estágio, estágio ativo — também acompanha o botão físico |
| ⚡ Polling rate | 125 · 250 · 500 · 1000 Hz |
| 📐 Sensor | lift-off 1/2 mm, angle snapping, ripple control |
| 💡 Iluminação | desligada, fixa, respirando, cor do DPI; velocidade e cor |
| 😴 Energia | tempo para dormir, sono profundo, debounce |

### 📷 Anker PowerConf C200 (webcam USB)
Sem o AnkerWork no Mac: o SharkBar ajusta a câmera pelos controles UVC padrão. Ela não aparece na barra de menu, só no popover (quando conectada) e na página **Câmera**, com prévia ao vivo fixa no topo.

| | |
|---|---|
| 🔭 Enquadramento | campo de visão 95° · 78° · 65°, zoom digital 1–4×, mover o recorte ±10° |
| 🎨 Imagem | brilho, contraste, saturação, nitidez, gama |
| ☀️ Exposição e cor | exposição e balanço de branco (2300–6500 K) automáticos ou manuais, anti-flicker 50/60 Hz |
| 🎯 Foco | automático ou manual |
| 💾 Memória | reaplica seus ajustes sempre que a câmera conecta |

Microfone (ângulo de captação, redução de ruído) e firmware usam o protocolo próprio da Anker e continuam só no AnkerWork.

### 🧩 Widgets de mesa
| Widget | Tamanhos | O que tem |
|---|---|---|
| **Fone & Mouse** | P · M · G | bateria dos dois; o grande traz botões de ANC, DPI e polling |
| **BlackShark V3 Pro** | P · M | bateria, modo de áudio e botões Off / ANC / Ambiente |
| **Attack Shark X6** | P · M | bateria, botões de estágio de DPI e de polling rate |

Os botões funcionam direto no widget — sem abrir o app.

### 🎛️ Central de Controle (macOS 26+)
Em **Central de Controle › Editar Controles** aparecem: *Modo de áudio do fone*, *Cancelamento de ruído*,
*Modo ambiente*, *DPI do mouse* e *Bateria do fone e mouse*. Dá para colocá-los também na barra de menu.

### Também
- Detecta se cada aparelho está no **dongle 2.4 GHz**, no **cabo USB** ou no **Bluetooth**.
- **Inicia com o Mac** (pode desligar no painel).

## 📥 Instalação

1. Baixe o **`SharkBar.dmg`** na [página de releases](../../releases/latest) e abra.
2. Arraste o **SharkBar** para a pasta **Aplicativos** na janela que aparece.
3. Na primeira vez, o macOS vai bloquear (o app não é assinado por um desenvolvedor Apple pago).
   Libere de um destes jeitos:
   - **Ajustes do Sistema › Privacidade e Segurança** → "Abrir Mesmo Assim", ou
   - no Terminal:
     ```bash
     xattr -dr com.apple.quarantine /Applications/SharkBar.app
     ```
4. Abra o SharkBar. Se o macOS pedir acesso ao **Bluetooth**, aceite — é só para saber se os aparelhos estão conectados por BT.

> Os controles funcionam pelos **dongles USB 2.4 GHz** (e pelo cabo, no fone). Por Bluetooth,
> o app só mostra conexão e bateria — os protocolos de configuração não passam por BT.

## 🛠️ Compilar

Precisa do Xcode (ou das Command Line Tools) — sem projeto Xcode, só `swiftc`:

```bash
./build.sh               # compila para este Mac, instala em ~/Applications e abre
RELEASE=1 ./build.sh     # binário universal + instalador build/SharkBar.dmg
```

O `build.sh` também gera os metadados de App Intents (`appintentsmetadataprocessor`), que o Xcode
normalmente cria — sem eles os botões dos widgets, os controles e as ações do app Atalhos não aparecem.
Widgets e controles leem o estado de `~/Library/Caches/dev.sharkbar.app/` e mandam comandos ao app
por notificações Darwin (a sandbox do widget não acessa o USB).

| Pasta | Conteúdo |
|---|---|
| `Shared/` | Protocolos HID ([BlackShark](Shared/BlackSharkProtocol.swift), [Attack Shark](Shared/AttackSharkProtocol.swift)) e estado compartilhado app ↔ widget |
| `App/` | Transporte IOKit HID, controladores, perfis, automações, avisos, HUD, atalhos, ações do app Atalhos |
| `App/UI/` | Popover e janela (páginas de cada aparelho, perfis, automação, bateria, ajustes) |
| `Widget/` | Extensão WidgetKit: widgets, controles da Central de Controle e App Intents |
| `Support/` | Info.plist, entitlements, ícone ([gerador](Support/Icon/make_icon.swift)) |
| `tools/` | Sondas em Python (`pip install hidapi`) para investigar os aparelhos |

## 🔬 Protocolos

<details>
<summary><b>Razer BlackShark V3 Pro</b> (dongle <code>1532:0577</code>, cabo <code>1532:0576</code>)</summary>

Relatórios HID **output/input de 64 bytes**, report ID `0x02`, coleção vendor `FF14:0001`:

```
[0] 02  [2] 60  [6] 4+n  [9] 80  [10] comando  [12] n  [13..] dados  [62] XOR(0..61)
```

| GET | SET | |
|---|---|---|
| `21` | — | bateria % |
| `2A` | — | carregando |
| `12` | `92` | ANC: modo (0 off, 1 ANC, 80 ambiente) + nível 1–10 |
| `15` + slot | `95` | EQ do fone (10 bandas, sinal-magnitude) |
| `60` + slot | `E0` | tabela de slots (ativo/habilitado) |
| `16` / `17` | `96` / `97` | preset / EQ do microfone |
| `19` | `99` | sidetone |
| `2C` | `AC` | desligamento automático |
| `55` | — | mute do microfone |

Escritas de EQ do fone ficam entre `E1 01` e `E1 02`. A resposta tem `[1] = 02` em caso de sucesso.
</details>

<details>
<summary><b>Attack Shark X6</b> (dongle Beken <code>1d57:fa60</code>, interface 2)</summary>

Configuração por **SET_REPORT feature**; o mouse **não permite ler** as configurações de volta,
então o app guarda o estado e reenvia o relatório completo a cada mudança.

| Report | Tamanho | Conteúdo |
|---|---|---|
| `0x04` | 52 B | DPI (`DPI/50 − 1`, 16 bits), máscara de estágios, estágio ativo, cores, lift-off, angle, ripple; checksum = soma de `[3..49]` em `[50..51]` |
| `0x05` | 13 B | iluminação, cor, velocidade, sleep (`min×2`), sono profundo, debounce; checksum em `[11..12]` |
| `0x06` | 9 B | polling: `1000/Hz` e complemento |
| `0x08` | 59 B | ação de cada um dos 7 botões; macro = `12 00 <grupo>`; checksum de `[3..56]` em `[57..58]` |
| `0x09` | 3 × 64 B | macro (experimental): bloco de 128 B com repetições, eventos `(atraso/10 \| flag, tecla HID)` e checksum |

O dongle confirma com o input report `03 10 50 00 <id>` e envia `03 10 40 01 <bateria/10>` como heartbeat.
</details>

<details>
<summary><b>Anker PowerConf C200</b> (UVC <code>291a:3369</code>)</summary>

Requisições de controle UVC 1.1 (`GET_CUR/MIN/MAX/RES/DEF`, `SET_CUR`) no endpoint 0, para o Camera Terminal (id 1)
e a Processing Unit (id 2) da interface VideoControl. Funciona com a câmera em uso por outro app.
Os controles disponíveis vêm do `bmControls` dos descritores. O campo de visão do AnkerWork é recorte digital:
zoom = tan(47,5°) / tan(fov/2) → 100, 135 e 171. A unidade de extensão `a29e7641-de04-47e3-8b2b-f4341aff003b`
(id 6) é um canal proprietário de 60 bytes e não é usada.

O dongle do Attack Shark também usa o fabricante `0x291A`, por isso a câmera é reconhecida pelo produto.
</details>

## 🙏 Créditos

O mapeamento dos protocolos se apoia no trabalho de engenharia reversa de:
- [openrazer/openrazer#2838](https://github.com/openrazer/openrazer/issues/2838) e
  [infinityInfinite/secbird#18](https://github.com/infinityInfinite/secbird/pull/18) — BlackShark V3 Pro
- [blak0p/attack-shark-linux](https://github.com/blak0p/attack-shark-linux) — Attack Shark X6

Tudo foi conferido nos aparelhos reais no macOS.

## ⚠️ Aviso

Projeto independente, sem relação com Razer Inc. ou Attack Shark. Os nomes são usados só para
identificar os aparelhos compatíveis. Use por sua conta e risco — no X6, "Enviar tudo" substitui a
configuração que está no mouse.

Licença [MIT](LICENSE).
