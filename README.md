# pdvtec-automacao-pdv

Automação das atualizações de PDV da **PDVTEC**. O repositório concentra os scripts
executados nos pontos de venda (Linux e Windows), os manifestos de lojas e o
`Jenkinsfile` que orquestra o rollout. O GitHub valida scripts e manifestos a cada
Pull Request; o Jenkins aplica a versão nas lojas em ondas, com backup antes e
rollback automático em caso de falha.

## Estrutura de pastas

| Caminho | Conteúdo |
| --- | --- |
| `config/` | Manifestos de lojas por ambiente: `lojas-piloto.json` (onda canário) e `lojas-producao.json` (onda principal). |
| `scripts/linux/` | Scripts Bash executados nos PDVs Linux: `backup-pdv.sh`, `atualizar-pdv.sh`, `healthcheck-pdv.sh`, `rollback-pdv.sh`. |
| `scripts/windows/` | Equivalentes em PowerShell para os PDVs Windows, com os mesmos quatro papéis. |
| `tools/` | `validar-manifesto.js` — validador dos manifestos em Node.js puro, sem dependências. |
| `Jenkinsfile` | Pipeline declarativo: validação → aprovação manual → loja piloto → demais lojas. |
| `.github/workflows/` | `lint-scripts.yml` — checagem de sintaxe dos scripts e validação dos manifestos no CI. |

## Variáveis de ambiente

Os scripts não têm caminhos fixos obrigatórios: todos leem variáveis de ambiente e
caem em um padrão quando elas não estão definidas. As mesmas variáveis valem para
Linux e Windows.

| Variável | Finalidade | Padrão Linux | Padrão Windows |
| --- | --- | --- | --- |
| `PDV_DIR` | Diretório de instalação do PDV. | `/opt/pdvtec/pdv` | `C:\pdvtec\pdv` |
| `PDV_BACKUP_DIR` | Diretório onde os backups são gravados. | `/opt/pdvtec/backups` | `C:\pdvtec\backups` |
| `PDV_SERVICE_NAME` | Nome do serviço do PDV a parar/iniciar. | `pdv-servico` | `pdv-servico` |
| `PDV_PACOTE_PATH` | Raiz dos pacotes de versão (`<raiz>/<versao>/`). | `/opt/pdvtec/pacotes` | `C:\pdvtec\pacotes` |

## Uso dos scripts

Linux:

```bash
chmod +x scripts/linux/*.sh
./scripts/linux/backup-pdv.sh "1.0.0"
./scripts/linux/atualizar-pdv.sh "1.0.0"
./scripts/linux/healthcheck-pdv.sh
./scripts/linux/rollback-pdv.sh     # apenas se o healthcheck reprovar
```

Windows (PowerShell):

```powershell
.\scripts\windows\backup-pdv.ps1 -Versao "1.0.0"
.\scripts\windows\atualizar-pdv.ps1 -Versao "1.0.0"
.\scripts\windows\healthcheck-pdv.ps1
.\scripts\windows\rollback-pdv.ps1   # apenas se o healthcheck reprovar
```

Validação de manifesto:

```bash
node tools/validar-manifesto.js config/lojas-piloto.json
```

## Pipeline Jenkins

O `Jenkinsfile` recebe três parâmetros: `VERSAO_PACOTE`, `LABEL_PILOTO` e
`LABEL_PRODUCAO`. Os dois últimos são os *labels* dos agentes Jenkins instalados nas
lojas e devem bater com o campo `label` dos manifestos em `config/`.

Ordem de execução:

1. **Validar Pacote e Scripts** — sintaxe dos scripts e manifestos; falha aqui aborta tudo.
2. **Aprovar Execucao em Producao** — aprovação manual obrigatória.
3. **Onda 1 — Loja Piloto** — backup, atualização e healthcheck na loja canário.
4. **Onda 2 — Demais Lojas** — mesma sequência no restante do parque.

Em qualquer uma das ondas, se um passo falhar, o rollback é acionado naquele
agente, restaurando o último backup. A onda continua marcada como `FAILURE`: um
rollback bem-sucedido significa que a loja voltou ao estado anterior, não que a
atualização deu certo.

### Pré-requisito: a Shared Library

O `Jenkinsfile` importa a biblioteca `pdvtec-shared-library`:

```groovy
@Library('pdvtec-shared-library@main') _
```

A mecânica de cada onda — backup → atualização → healthcheck, com rollback
automático — vive no step `executarOndaPdv` dessa biblioteca. Este repositório
mantém os scripts que rodam dentro do PDV; a biblioteca é a cola entre eles e o
Jenkins.

**Sem a biblioteca cadastrada, o pipeline falha no carregamento**, antes de
qualquer estágio, com `unable to resolve class` ou
`No such library: pdvtec-shared-library`. O cadastro é feito uma vez, em
**Manage Jenkins → System → Global Pipeline Libraries**, com *Name* =
`pdvtec-shared-library`. As instruções completas estão no README do repositório
[pdvtec-shared-library](https://github.com/Davimgjanusz/pdvtec-shared-library).

Note também o `checkout scm` no início de cada onda: ele é obrigatório. O
`@Library` disponibiliza os *steps*, não os scripts — estes precisam estar no
workspace do agente da loja, e o checkout tem de acontecer dentro do estágio que
declara o `agent`.

## Fluxo de contribuição

O repositório trabalha com duas branches de longa duração, e nenhuma delas aceita
*push* direto:

- **`develop`** — branch de integração. É o destino de todo trabalho novo.
- **`main`** — branch estável, espelha o que está liberado para as lojas.

O caminho de uma alteração é sempre `feat/...` → `develop` → `main`.

### 1. Desenvolvimento: branch de feature → `develop`

1. Crie um branch a partir de `develop`, nunca de `main`, usando o prefixo adequado:
   - `feat/...` para novas funcionalidades (ex.: `feat/healthcheck-http`);
   - `fix/...` para correções (ex.: `fix/rollback-sem-backup`).

   ```bash
   git switch develop && git pull
   git switch -c feat/healthcheck-http
   ```
2. Faça commits pequenos e descritivos, em português.
3. Abra um **Pull Request** para `develop` explicando o que muda e como foi testado.
4. Aguarde a **validação automática** (workflow `Validacao de Scripts e Manifestos`,
   que roda nos PRs para `develop` e para `main`). PR com CI vermelho não é revisado.
5. Obtenha a **revisão e aprovação** de ao menos um mantenedor.
6. Só então o merge em `develop` é feito.

### 2. Promoção: `develop` → `main`

A promoção é feita por um PR de `develop` para `main`, que funciona como o
candidato de release:

1. Abra o PR `develop` → `main` listando as alterações que entram.
2. O mesmo workflow roda novamente sobre a `main` de destino.
3. Após aprovação e merge, a versão correspondente é aplicada nas lojas pelo
   pipeline Jenkins (piloto primeiro, depois o restante do parque).

Alterações em `scripts/` e no `Jenkinsfile` afetam o parque inteiro — descreva no
PR o impacto e o plano de rollback.

Antes de abrir o PR, rode localmente o que o CI vai rodar:

```bash
chmod +x scripts/linux/*.sh
for s in scripts/linux/*.sh; do bash -n "$s"; done
node tools/validar-manifesto.js config/lojas-piloto.json
node tools/validar-manifesto.js config/lojas-producao.json
```
