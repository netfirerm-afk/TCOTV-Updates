# Manutenção dos canais Android

## Identificação e compatibilidade

Cada aplicativo tem um pacote, um manifesto e um APK próprios. Mantenha os nomes e a capitalização dos arquivos. Para os canais ativos, a URL de consulta começa com `https://raw.githubusercontent.com/netfirerm-afk/TCOTV-Updates/main/` e termina com o nome do manifesto.

| Aplicativo | Nome da tag | Arquivo da release | Manifesto na raiz |
|---|---|---|---|
| TCoTV | `v{versionName}` | `TCOTV.apk` | `tcotv-update.json` |
| Compras Franci Teco | `compras-v{versionName}` | `Compras-Franci-Teco.apk` | `compras-franci-teco-update.json` |
| TCoTube, reservado | `tcotube-v{versionName}` | `TCoTube.apk` | `tcotube-update.json` |

O JSON usa UTF-8 e seis campos. `packageName` identifica o aplicativo. `versionCode` é um inteiro positivo e `versionName` é a versão exibida ao usuário. `apkUrl` deve apontar para o APK da release correta neste repositório por HTTPS. `sha256` contém os 64 dígitos hexadecimais do hash do arquivo APK. A impressão do certificado é verificada separadamente. `notes` resume as mudanças.

## Verificações sem publicação

Na raiz de uma cópia local, com PowerShell 7, execute `pwsh -NoProfile -File ./scripts/Validate-Manifests.ps1`. O script verifica os dois manifestos ativos. A opção `-CheckUrls` consulta os endereços. A opção `-VerifyApkHash` lê os APKs para comparar os hashes. Os relatórios ficam em `.local-validation/`, fora do Git.

## Próxima atualização autorizada

1. Prepare a compilação localmente. Confira o pacote e as versões no APK. Compare o certificado com a referência do aplicativo e teste a atualização sobre uma instalação anterior.
2. Valide o arquivo e calcule o SHA-256. Mantenha o manifesto e o APK atuais até a validação da nova versão.
3. Com autorização de publicação, disponibilize o novo APK, confira o download e o hash e só então altere o manifesto correspondente. Os outros canais permanecem inalterados.
4. Mantenha um APK corrente por aplicativo. Antes de retirar qualquer versão antiga, confirme o funcionamento do novo canal, preserve uma cópia privada e obtenha autorização para a remoção. As releases históricas existentes foram preservadas.

## TCoTube

O [modelo](modelos/tcotube-update.json) fica fora da raiz e não é um feed ativo. Não o promova enquanto houver risco de oferecer a nova assinatura a instalações antigas. Primeiro defina uma migração que proteja os dados do usuário, confirme a compatibilidade do cliente com o manifesto e valide o certificado da nova linha de distribuição. Inclua o novo canal no validador somente ao ativá-lo.
