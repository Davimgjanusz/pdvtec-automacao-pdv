// PDVTEC - Jenkinsfile de referencia para integrar com o portal de Atualizacoes.
// Parte do Jenkinsfile atual (validacao + aprovacao) e acrescenta o que faltava:
//   - os parametros que o portal envia (EXECUCAO_ID, SCRIPT_VERSAO_ID, SCRIPT_CHAVE, CODFON_VERSAO)
//   - baixar o script importado no portal e CONFERIR o hash (so se houver SCRIPT_VERSAO_ID)
//   - RODAR a atualizacao de verdade (hoje o pipeline so valida; nunca atualiza)
//   - RETORNAR o resultado + o sha256 ao portal (fecha o laco de integridade e conclui a execucao)
//
// CREDENCIAIS a criar no Jenkins (Secret text):
//   pdvtec-portal-url     -> URL base do portal (ex.: https://portal.suaempresa)
//   pdvtec-script-token   -> PDVTEC_SCRIPT_TOKEN   (buscar script)
//   pdvtec-callback-token -> PDVTEC_CALLBACK_TOKEN (reportar resultado)
//
// NAO TESTADO contra ambiente real. Revise e valide em laboratorio.

pipeline {
    // Tudo no agente da loja: assim o post{always} tem o workspace para ler o sha e dar o curl.
    agent { label "${params.LOJA_ID}" }

    parameters {
        string(name: 'LOJA_ID',            defaultValue: 'loja-01',                description: 'Label do agente / loja')
        string(name: 'PERFIL_MANIFESTO',   defaultValue: 'config/lojas-piloto.json', description: 'Caminho do manifesto')
        choice(name: 'ESCOPO_ATUALIZACAO', choices: ['completo', 'codfon', 'bibliotecas', 'modulo_phppdv'], description: 'Escopo')
        booleanParam(name: 'AUTO_APROVAR', defaultValue: false,                     description: 'true nas execucoes via portal')
        // --- acrescentados para a integracao com o portal ---
        string(name: 'EXECUCAO_ID',        defaultValue: '', description: 'Id da execucao no portal (retorno)')
        string(name: 'SCRIPT_VERSAO_ID',   defaultValue: '', description: 'Versao do script importado a baixar e rodar')
        string(name: 'SCRIPT_CHAVE',       defaultValue: '', description: 'Chave do script (informativo)')
        string(name: 'CODFON_VERSAO',      defaultValue: '', description: 'Numero do Codfon 837-851 (codfon/completo)')
        string(name: 'PHP_VERSAO',         defaultValue: '', description: 'Versao do modulo PHP em pontos (modulo_phppdv/completo)')
    }

    environment {
        PORTAL    = credentials('pdvtec-portal-url')
        CB_TOKEN  = credentials('pdvtec-callback-token')
        // RESULTADO comeca em falha: se algo quebrar antes do fim, o portal recebe "falha".
        RESULTADO = 'falha'
    }

    stages {
        stage('Validar Pacote e Scripts') {
            steps {
                echo "Loja: ${params.LOJA_ID} | Escopo: ${params.ESCOPO_ATUALIZACAO} | Execucao: ${params.EXECUCAO_ID}"
                sh '''
                    set -e
                    chmod +x scripts/linux/*.sh
                    for f in atualizar-pdv atualizar_pdv_ci backup-pdv healthcheck-pdv rollback-pdv; do
                        [ -f "scripts/linux/$f.sh" ] && bash -n "scripts/linux/$f.sh"
                    done
                    node tools/validar-manifesto.js "${PERFIL_MANIFESTO}"
                '''
            }
        }

        stage('Baixar e conferir o script do portal') {
            when { expression { params.SCRIPT_VERSAO_ID?.trim() } }
            steps {
                withCredentials([string(credentialsId: 'pdvtec-script-token', variable: 'SCRIPT_TOKEN')]) {
                    sh '''
                        set -eu
                        esperado=$(curl -fsS -D - -o script_portal.sh \
                            -H "x-pdvtec-token: $SCRIPT_TOKEN" \
                            "$PORTAL/api/jenkins/script?versao=$SCRIPT_VERSAO_ID" \
                            | awk 'tolower($1)=="x-script-sha256:"{print tolower($2)}' | tr -d "\\r")
                        baixado=$(sha256sum script_portal.sh | awk '{print $1}')
                        # Confere o transporte antes de rodar. O portal confere de novo, contra o esperado congelado.
                        [ "$esperado" = "$baixado" ] || { echo "Hash do script nao confere"; exit 1; }
                        printf '%s' "$baixado" > script.sha
                        echo "Script conferido: $baixado"
                    '''
                }
            }
        }

        stage('Aprovar Execucao em Producao') {
            when { expression { !params.AUTO_APROVAR } }
            steps {
                input message: "Confirmar atualizacao (${params.ESCOPO_ATUALIZACAO}) na ${params.LOJA_ID}?", ok: 'Aprovar Atualizacao'
            }
        }

        stage('Atualizar o PDV') {
            steps {
                script {
                    // O runner le ESCOPO/CODFON do ambiente, verifica o operador e aplica.
                    // returnStatus captura o codigo de saida: 0 sucesso, 10 operador logado, outro falha.
                    def rc = sh(returnStatus: true, script: '''
                        sudo --preserve-env=ESCOPO_ATUALIZACAO,CODFON_VERSAO,PHP_VERSAO \
                             ESCOPO_ATUALIZACAO="$ESCOPO_ATUALIZACAO" \
                             CODFON_VERSAO="$CODFON_VERSAO" \
                             PHP_VERSAO="$PHP_VERSAO" \
                             bash scripts/linux/atualizar_pdv_ci.sh
                    ''')
                    if (rc == 0) {
                        env.RESULTADO = 'sucesso'
                    } else if (rc == 10) {
                        env.RESULTADO = 'pulada_operador'   // caixa em uso: o portal reagenda
                    } else {
                        env.RESULTADO = 'falha'
                        error("atualizar_pdv_ci.sh retornou ${rc}")
                    }
                }
            }
        }
    }

    post {
        always {
            // Retorno ao portal: resultado + sha do script que rodou. Fecha o laco e conclui a execucao.
            // || true: se o portal estiver inalcancavel, nao quebra o build (console/agendador concluem).
            withCredentials([string(credentialsId: 'pdvtec-callback-token', variable: 'CB')]) {
                sh '''
                    set +x
                    [ -n "${EXECUCAO_ID:-}" ] || exit 0
                    sha=""; [ -f script.sha ] && sha=$(cat script.sha)
                    body="{\\"execucao_id\\":\\"$EXECUCAO_ID\\",\\"resultado\\":\\"${RESULTADO:-falha}\\""
                    [ -n "$sha" ] && body="$body,\\"sha256\\":\\"$sha\\""
                    body="$body}"
                    curl -fsS -X POST "$PORTAL/api/jenkins/execucao" \
                        -H "x-pdvtec-token: $CB" \
                        -H "Content-Type: application/json" \
                        --data "$body" || true
                '''
            }
            echo "Build ${currentBuild.currentResult} | loja=${params.LOJA_ID} | resultado-portal=${env.RESULTADO}"
        }
    }
}
