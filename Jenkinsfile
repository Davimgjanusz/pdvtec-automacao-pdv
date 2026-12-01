// Pipeline de atualizacao dos PDVs da PDVTEC.
// Fluxo: valida scripts e manifestos -> aprovacao manual -> onda piloto -> demais lojas.
// Em caso de falha em qualquer onda, o rollback e disparado no proprio agente.
//
// A mecanica de cada onda (backup -> atualizacao -> healthcheck, com rollback
// automatico e relancamento da falha) vive na shared library
// pdvtec-shared-library, no step executarOndaPdv. Este arquivo descreve apenas
// QUAIS ondas existem e em QUAIS agentes elas rodam.
//
// O `_` ao final do @Library e obrigatorio: e o alvo da anotacao quando nao se
// importa uma classe especifica.
@Library('pdvtec-shared-library@main') _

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
                // Obrigatorio: executarOndaPdv roda os scripts de scripts/
                // relativos ao workspace DESTE agente. O @Library traz os
                // steps da biblioteca, nao os scripts.
                checkout scm

                // Substitui backup + atualizacao + healthcheck + rollback no
                // post{failure}. O step ja aciona o rollback na primeira falha
                // e relanca a excecao, deixando o estagio FAILURE.
                executarOndaPdv(
                    versao: params.VERSAO_PACOTE,
                    sistema: 'linux'
                )
            }
        }

        // Onda principal: executada somente se o piloto tiver sido aprovado.
        stage('Onda 2 - Demais Lojas') {
            agent {
                label "${params.LABEL_PRODUCAO}"
            }
            steps {
                checkout scm

                // Parque maior e mais heterogeneo que o piloto: tolera um PDV
                // que demore mais para subir antes de declarar falha.
                executarOndaPdv(
                    versao: params.VERSAO_PACOTE,
                    sistema: 'linux',
                    retentativas: 5,
                    intervaloSegundos: 10
                )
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
