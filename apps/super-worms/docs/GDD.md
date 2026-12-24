# Super Worms — Game Design Document (GDD)

> **Status:** Decisões fechadas para o vertical slice Android landscape (Godot 4.7.2, `br.com.allanbatista.superworms`).

## 1. Visão Geral

- **Gênero:** Real-Time 2.5D Underground Arena / Artillery Shooter (inspirado em *Liero*).
- **Plataforma alvo:** Android (landscape 16:9, `1280×720` lógico).
- **Direção visual:** 2.5D estilizado (não fotorrealista, não infantil/fofo).
- **Base técnica:** Lógica, física, colisão, balística e escavação **estritamente em 2D (X/Y)**. Personagens, ferramentas, armas, caixas, luzes e VFX em **3D estilizado**.
- **Cenário (corte transversal limpo):** Massa sólida de terra estilizada (`200×200` com personagem de tamanho `1.0`, parametrizável em `GameConfig`). Túneis revelam **apenas uma parede escura e lisa** — **proibido** criar cavernas de fundo, estalactites ou cristais.

## 2. Escala do Mapa (Parametrizável)

- Altura aproximada do personagem: `1.0` unidade de mundo.
- Tamanho padrão do mapa: `200 × 200` unidades (`8 × 8` chunks de `25 × 25`).
- Borda externa indestrutível (`BEDROCK`): 3 unidades.
- Cavidade inicial de cada jogador/bot: círculo de raio `3.2` unidades, isolado em setores distintos do mapa.
- Todos os parâmetros residem em `scripts/autoload/game_config.gd` para ajuste futuro sem retrabalho.

## 3. Controles Mobile (Twin-Stick Landscape) — Recomendação Adotada

| Controle | Posição | Função |
| --- | --- | --- |
| Analógico esquerdo | Inferior esquerdo | Move horizontalmente, define direção de escavação e **pula ao inclinar para cima (`y > 0.65`)** |
| Analógico direito | Inferior direito | Mira 360° e **aciona automaticamente** ao ultrapassar deadzone (`0.35`): atira (arma) ou escava (pá/picareta/broca) |
| `DIG` | Direita (superior) | Escavação rápida na direção atual usando a melhor ferramenta possuída |
| `HOOK` | Direita (médio) | Lança e mantém a corda ninja (grappling hook); soltar desacopla |
| `WEAPON` | Direita (inferior) | Alterna rapidamente entre ferramentas e armas desbloqueadas |
| `JUMP` | Direita (apoio) | Pulo dedicado opcional para quem prefere separar pulo do stick esquerdo |
| `SHOP` | Topo esquerdo (junto às moedas) | Abre/fecha a loja rápida de armas, ferramentas, recarga e evolução |

Fallback desktop (para testes): `WASD`/setas (mover/cavar), `Espaço`/`W` (pular), mouse (mira 360° + clique esquerdo atira/cava), `E`/clique direito (corda ninja), `F` (escavar), `Q`/scroll (trocar arma), `B` (loja).

## 4. Economia, Ferramentas, Pedras e Evolução

### 4.1 Tipos de Terreno

- `AIR` — túnel aberto (fundo escuro e liso).
- `DIRT` — terra comum (escavável com **pá**).
- `HARD_ROCK` — pedra densa (bloqueia a pá; exige **picareta**, **broca** ou **explosivo**).
- `BEDROCK` — limite indestrutível do mapa.

Veios de minério incrustados (`ORE_COPPER`, `ORE_GOLD`, `ORE_GEM`) aparecem distribuídos no subsolo e liberam moedas coletáveis ao serem escavados.

### 4.2 Fontes de Moedas

| Origem | Recompensa |
| --- | --- |
| Terra comum com pepita (chance 8%) | +1 a +2 moedas |
| Veio de cobre (terra) | +3 moedas |
| Pedra dura quebrada | +4 moedas |
| Veio de ouro (pedra/terra profunda) | +8 moedas |
| Veio de gema ciano (raro) | +15 moedas |
| Caixa de suprimentos ciano | +10 moedas + item/arma |
| Eliminação de inimigo | +25 moedas + drop físico (10–18 moedas) |

### 4.3 Arsenal e Ferramentas

| ID | Tipo | Custo | Efeito |
| --- | --- | --- | --- |
| `shovel` | Ferramenta | Inicial | Cava `DIRT` e cobre; **não quebra** `HARD_ROCK` |
| `pickaxe` | Ferramenta | 35 moedas | Cava `DIRT` mais rápido e **quebra `HARD_ROCK`**, ouro e gemas |
| `drill` | Ferramenta | 110 moedas | Broca/Plasma Cutter: escava túnel largo rápido, quebra pedra e causa dano corpo a corpo |
| `pistol` | Arma | 30 moedas | Pistola tática, 12/48 munição, dano 16 |
| `shotgun` | Arma | 65 moedas | Escopeta subterrânea, 5 projéteis em leque, dano 10×5 |
| `plasma_rifle` | Arma | 75 moedas | Rifle de plasma, alta cadência, dano 14, luz ciano emissiva |
| `launcher` | Arma | 120 moedas | Lança-foguetes: explosão radial abre cratera e quebra `HARD_ROCK`, dano 58 |

Utilitários na loja rápida:
- **Munição (+1 carga da arma atual):** 20 moedas
- **Kit Médico (+50 HP):** 25 moedas

### 4.4 Evolução do Personagem (`Recruit → Combatant → Veteran`)

O jogador pode evoluir **automaticamente** ao atingir marcos de exploração/combate **ou comprando** a promoção na loja com moedas:

1. **Stage 1 — Recruit (inicial):** 100 HP, 0 escudo, velocidade 1.0×, visual limpo com cinto e pá.
2. **Stage 2 — Combatant:** 130 HP, 30 escudo, velocidade 1.08×, capacete e colete tático. Desbloqueio: `90` moedas **ou** `2` caixas coletadas.
3. **Stage 3 — Veteran:** 170 HP, 60 escudo, velocidade 1.15×, recarga 20% mais rápida, armadura pesada com visor emissivo. Desbloqueio: `200` moedas **ou** `4` caixas coletadas + `2` abates.

## 5. Modos de Jogo, Bots e Rede

- **Solo vs Bots:** jogador contra bots em mapa 200×200.
- **PvP (Todos contra Todos):** jogadores humanos (e/ou bots para completar até 4–6 combatentes).
- **Equipes (2v2 / até 3v3):** times Verde vs Coral; bots completam automaticamente vagas sem jogadores humanos.
- **Multiplayer em Rede (LAN/UDP):** via `ENetMultiplayerPeer` nativo do Godot (Host / Join por IP e porta, padrão `24560`).
- **Condição de vitória:** meta de eliminações (configurável, padrão `10` abates) ou maior pontuação ao fim do tempo (`05:00`), com respawn em nova cavidade segura após 3s.

## 6. Idiomas (i18n)

- `pt_BR` (padrão/fallback)
- `en_US`
- `es`
- Troca instantânea em runtime no menu principal e durante a partida.
