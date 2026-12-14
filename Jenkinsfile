pipeline {
    agent none

    parameters {
        string(
            name: 'LOJA_ID',
            defaultValue: 'loja-01',
            description: 'Label do agente ou identificador da loja'
        )
        string(
            name: 'PERFIL_MANIFESTO',
            defaultValue: 'config/lojas-piloto.json',
            description: 'Caminho do manifesto da versao do PDV'
        )
        choice(
            name: 'ESCOPO_ATUALIZACAO',
            choices: ['completo', 'codfon', 'bibliotecas', 'modulo_phppdv'],
            description: 'Escopo da atualizacao do PDV'
        )
        booleanParam(
            name: 'AUTO_APROVAR',
            defaultValue: false,
            description: 'Marcar true para execucoes automaticas via API/interface'
        )
    }

    stages {
        stage('Validar Pacote e Scripts') {
            agent { label "${params.LOJA_ID}" }
            steps {
                echo "Parametros recebidos -> Loja: ${params.LOJA_ID} | Manifesto: ${params.PERFIL_MANIFESTO} | Escopo: ${params.ESCOPO_ATUALIZACAO} | AutoAprovar: ${params.AUTO_APROVAR}"
                sh '''
                    set -e
                    chmod +x scripts/linux/atualizar-pdv.sh scripts/linux/backup-pdv.sh scripts/linux/healthcheck-pdv.sh scripts/linux/rollback-pdv.sh
                    bash -n scripts/linux/atualizar-pdv.sh
                    bash -n scripts/linux/backup-pdv.sh
                    bash -n scripts/linux/healthcheck-pdv.sh
                    bash -n scripts/linux/rollback-pdv.sh
                    node tools/validar-manifesto.js "${PERFIL_MANIFESTO}"
                '''
            }
        }

        stage('Aprovar Execucao em Producao') {
            when {
                expression { !params.AUTO_APROVAR }
            }
            steps {
                input message: "Confirmar atualizacao (${params.ESCOPO_ATUALIZACAO}) na ${params.LOJA_ID}?", ok: 'Aprovar Atualizacao'
            }
        }
    }

    post {
        always {
            echo "Build finalizado (${currentBuild.currentResult}) para loja=${params.LOJA_ID}, escopo=${params.ESCOPO_ATUALIZACAO}, manifesto=${params.PERFIL_MANIFESTO}"
        }
    }
}
