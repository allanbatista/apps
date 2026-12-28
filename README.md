# apps

Diretório centralizador dos aplicativos, com cada app em seu próprio repositório vinculado como submódulo.

## Estrutura

| Caminho | Repositório | Branch |
| --- | --- | --- |
| `apps/lista-da-ale` | [lista-da-ale](https://github.com/allanbatista/lista-da-ale) (privado) | `develop` |
| `apps/mata-barata-app` | [mata-barata-app](https://github.com/allanbatista/mata-barata-app) | `master` |
| `apps/melodia-do-sorriso` | [melodia-do-sorriso](https://github.com/allanbatista/melodia-do-sorriso) | `main` |
| `apps/android-app-block-any-call-not-in-contacts` | [android-app-block-any-call-not-in-contacts](https://github.com/allanbatista/android-app-block-any-call-not-in-contacts) | `master` |
| `website` | [apps-website](https://github.com/allanbatista/apps-website) | `main` |

## Clonar com submódulos

```bash
git clone --recurse-submodules git@github.com:allanbatista/apps.git
```

## Atualizar submódulos

```bash
git submodule update --remote --merge
```
