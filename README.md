# TCOTV-Updates

Central pública de atualizações Android. Os arquivos na raiz da branch `main` são os manifestos que os aplicativos consultam.

| Aplicativo | Pacote Android | Manifesto | Canal |
|---|---|---|---|
| TCoTV | `br.com.tcotv.player` | [tcotv-update.json](tcotv-update.json) | Ativo |
| Compras Franci Teco | `br.com.franciteco.compras` | [compras-franci-teco-update.json](compras-franci-teco-update.json) | Ativo |
| TCoTube independente | `br.com.tcotube.app` | [Modelo de tcotube-update.json](docs/modelos/tcotube-update.json) | Inativo |

O modelo do TCoTube contém campos vazios de propósito. Ele não aponta para um APK. A assinatura mudou e as instalações antigas não aceitam atualização direta com a nova chave. A ativação do canal depende de um plano de migração e da validação do aplicativo.

O Lucas+ recebe atualizações pelo Google Play.

## Manutenção

Consulte o [procedimento de validação](docs/MANUTENCAO.md). Este repositório não contém fontes dos aplicativos, chaves privadas nem rotinas de compilação.
