// Pipeline de atualizacao dos PDVs da PDVTEC.
// Fluxo: valida scripts e manifestos -> aprovacao manual -> onda piloto -> demais lojas.
// Em caso de falha em qualquer onda, o rollback e disparado no proprio agente.
pipeline {
    agent none

    options {
        buildDiscarder(logRotator(numToKeepStr: '30', daysToKeepStr: '60'))
        disableConcurrentBuilds()
        timestamps()
    }

    parameters {
        string(name: 'VERSAO_PACOTE', defaultValue: '1.0.0', description: 'Versão ou tag do pacote a ser aplicado')
        string(name: 'LABEL_PILOTO', defaultValue: 'loja-01', description: 'Label do agente da loja piloto')
        string(name: 'LABEL_PRODUCAO', defaultValue: 'pdv-producao', description: 'Label das lojas da onda principal')
    }

    stages {
        // Barreira de qualidade: nada vai para as lojas sem passar daqui.
        stage('Validar Pacote e Scripts') {
            agent any
            steps {
                sh '''
                    set -e
                    chmod +x scripts/linux/*.sh
                    # Um 'bash -n' por arquivo: passar o glob inteiro validaria
                    # apenas o primeiro script, pois os demais viram argumentos
                    # posicionais.
                    for s in scripts/linux/*.sh; do
                        echo "Validando $s"
                        bash -n "$s"
                    done
                    node tools/validar-manifesto.js config/lojas-piloto.json
                    node tools/validar-manifesto.js config/lojas-producao.json
                '''
            }
        }

        // Aprovacao humana obrigatoria antes de tocar em qualquer loja.
        stage('Aprovar Execucao em Producao') {
            agent none
            steps {
                input(
                    message: "Confirmar atualização da versão ${params.VERSAO_PACOTE} nas lojas?",
                    ok: 'Aprovar Atualização'
                )
            }
        }

        // Onda canario: uma unica loja valida a versao antes da liberacao geral.
        stage('Onda 1 - Loja Piloto') {
            agent {
                label "${params.LABEL_PILOTO}"
            }
            steps {
                sh '''
                    set -e
                    ./scripts/linux/backup-pdv.sh "${VERSAO_PACOTE}"
                    ./scripts/linux/atualizar-pdv.sh "${VERSAO_PACOTE}"
                    ./scripts/linux/healthcheck-pdv.sh
                '''
            }
            post {
                failure {
                    sh './scripts/linux/rollback-pdv.sh'
                }
            }
        }

        // Onda principal: executada somente se o piloto tiver sido aprovado.
        stage('Onda 2 - Demais Lojas') {
            agent {
                label "${params.LABEL_PRODUCAO}"
            }
            steps {
                sh '''
                    set -e
                    ./scripts/linux/backup-pdv.sh "${VERSAO_PACOTE}"
                    ./scripts/linux/atualizar-pdv.sh "${VERSAO_PACOTE}"
                    ./scripts/linux/healthcheck-pdv.sh
                '''
            }
            post {
                failure {
                    sh './scripts/linux/rollback-pdv.sh'
                }
            }
        }
    }

    post {
        success {
            echo "Atualização ${params.VERSAO_PACOTE} concluída com sucesso."
        }
        failure {
            echo "Falha detectada na atualização ${params.VERSAO_PACOTE}. Verifique os logs e o rollback."
        }
    }
}
