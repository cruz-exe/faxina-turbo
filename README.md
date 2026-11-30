# Faxina Turbo

Jogo de plataforma 2D de velocidade feito na Godot 4 para o Projeto Integrador do 1º trimestre da faculdade (Centro Universitário ENIAC). O tema era criar um jogo educativo ligado às ODS da ONU, e eu escolhi a ODS 11 (Cidades e Comunidades Sustentáveis) com apoio da ODS 12 (Consumo e Produção Responsáveis).

A ideia principal é simples: **o lixo é o seu combustível**. Você joga com o Beto, um gari, e o dash só recarrega quando ele encosta no chão ou pega um lixo no ar. Ou seja, a rota mais rápida é justamente a que limpa a cidade inteira. Eu queria que a mensagem fosse sentida jogando, e não só lida num texto.

![Tela de título](docs/img/titulo.png)

## Como é o jogo

- 17 fases, começando por um tutorial jogável no quintal do Seu Tonho e passando por Centro, Parque, Praia, Porto, galpão da cooperativa, obra, viaduto e mais, até a luta final.
- O cenário começa cinza e com fumaça, e vai ganhando cor conforme você coleta o lixo. O dia também vai passando ao longo das fases, da manhã até a madrugada no Porto.
- No fim de cada fase sai uma nota de **D até SSS**, que leva em conta o tempo, a porcentagem de lixo coletado e quantas vezes você caiu. Também aparece uma curiosidade real sobre lixo e reciclagem.
- Fases de raciocínio: na coleta seletiva você leva cada lixo colorido até a lixeira da cor certa (azul, vermelho, verde e amarelo) pra abrir o portão; tem pedra de entulho que só se move com o impacto do dash e bloco rachado que desmonta depois que você pisa.
- Ajudas pelo caminho: jato de bueiro que arremessa pra cima, caçamba que funciona como canhão e saco de lixo dourado que dá alguns segundos de turbo.
- Chefão no final: o Monstro de Lixo, montado com o lixo acumulado do Porto.
- NPCs com falas, cutscene do caminhão de lixo no começo de cada fase e um painel no canto da tela que mostra as teclas afundando quando você aperta.

| | |
|---|---|
| ![Centro poluído](docs/img/centro.png) | ![Praia](docs/img/praia.png) |
| ![Galpão da coleta seletiva](docs/img/galpao.png) | ![Chefão no Porto](docs/img/boss.png) |
| ![Cutscene do caminhão](docs/img/cutscene.png) | ![Tela de resultado](docs/img/resultado.png) |

## Controles

| Tecla | Ação |
|---|---|
| A / D ou setas | andar |
| Espaço (ou W / seta pra cima) | pular; segurar pula mais alto; na parede dá wall jump |
| Shift ou X | dash (dá pra mirar na diagonal com as setas) |
| C ou J | pegador de lixo: puxa o Beto até o lixo mais próximo |
| E | falar com NPC / soltar o lixo que está carregando |
| R | reiniciar a fase na hora |
| Enter | confirmar / próxima fase |
| Esc | voltar ao menu |
| Tab | esconder ou mostrar o painel de controles |

## Tecnologias

- Godot 4.4 (renderizador GL Compatibility)
- GDScript
- Pixel art em 640x360, escalada para 1280x720

Quase tudo é montado por código: as fases são desenhadas como texto em `levels.gd` (cada caractere vira um bloco, lixo, NPC etc.) e o `main.gd` monta o mapa, os menus, o HUD e as cutscenes em tempo de execução.

## Como jogar

### Baixando o executável (Windows)

Na aba [Releases](https://github.com/cruz-exe/faxina-turbo/releases) tem o `FaxinaTurbo.exe`. É só baixar e abrir, não precisa instalar nada. Como o executável não tem assinatura digital, o Windows pode mostrar um aviso; nesse caso clique em **Mais informações > Executar assim mesmo**.

### Abrindo o projeto na Godot

1. Baixe a [Godot 4.4](https://godotengine.org/download/archive/) (versão padrão, não precisa da .NET).
2. Clone o repositório:
   ```bash
   git clone https://github.com/cruz-exe/faxina-turbo.git
   ```
3. Abra a Godot, clique em **Importar** e escolha o arquivo `game/project.godot`.
4. Com o projeto aberto, aperte **F5** pra rodar.

Na primeira vez a Godot demora um pouco pra importar os assets, isso é normal.

## Estrutura

```
game/
├── project.godot      # configuração do projeto
├── main.tscn          # cena principal (só carrega o main.gd)
├── main.gd            # menus, HUD, cutscenes, notas, créditos e montagem das fases
├── levels.gd          # as 17 fases desenhadas em texto, tempos das medalhas, NPCs e curiosidades
├── player.gd          # física do Beto: corrida, pulo, dash, pegador e turbo
├── boss.gd            # comportamento do Monstro de Lixo
├── export_presets.cfg # configuração de exportação para Windows
└── assets/            # sprites, sons, fontes e partículas
docs/img/              # capturas de tela do jogo
```

Pra mexer nas fases, cada uma é um bloco de texto em `levels.gd`, e o `main.gd` transforma cada caractere em um objeto:

| Símbolo | O que vira | Símbolo | O que vira |
|---|---|---|---|
| `#` | chão | `E` | pedra de entulho (o dash empurra) |
| `P` | onde o Beto nasce | `V` | tapume (quebra com velocidade) |
| `F` | bandeira de chegada | `q` | bloco rachado (some e volta) |
| `T` | lixo | `D` | portão |
| `G` | lixo dourado (turbo) | `1`–`4` | lixo colorido da coleta seletiva |
| `l` | pilha de lixo | `5`–`8` | lixeira da cor correspondente |
| `M` | caçamba-canhão | `B` | chefão |
| `J` | jato de bueiro | `o` | caixote |
| `t` | trampolim | `i`, `c`, `b` | poste, cone e lixeira (decoração) |
| `k` | cristal de gancho | | |

No mesmo arquivo ficam os tempos das medalhas, as cores do céu de cada bairro, as placas do tutorial, as falas dos NPCs e as curiosidades do "Você sabia?".

## Créditos dos assets

A programação, o design das fases e parte da arte (sacos de lixo, caminhão, caçamba, calçadão, entulho, espinhos, carros, lixeiras, portão, tapume e garra do pegador) foram feitos para o projeto. O resto veio de pacotes gratuitos:

- [Kenney](https://kenney.nl): tiles, personagens, sons e kit de interface (CC0)
- Pixel Frog: personagem base do pacote Pixel Adventure, recolorido para o uniforme de gari (CC0)
- Eduardo Martinelli: casario colorido do fundo do Centro (CC0)
- ansimuz: mar e nuvens da Praia, do pacote Magic Cliffs (CC0)
- software_atelier: poste, cone e lixeira, do City Tileset (CC0)
- Tuomo Untinen: palmeira (CC-BY 3.0)
- BeamedEighth: teclas do teclado, do SimpleKeys
- Fontes: Pixelify Sans (SIL OFL 1.1) e Pixel Operator (CC0)

Os créditos também aparecem dentro do jogo, na tela de Créditos.

## Licença

O código está sob a licença MIT (veja [LICENSE](LICENSE)). Os assets de terceiros continuam com as licenças dos seus autores, listadas acima.
