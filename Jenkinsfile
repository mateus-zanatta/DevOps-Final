// ==========================================================
// PIPELINE CI/CD - FUNDAMENTOS DE DEVOPS
// Repositorio: https://github.com/mateus-zanatta/DevOps-Final
// Aplicacao:   app-node-crud (Node.js + Express)
// Destino:     app01 (192.168.56.3), usuario deploy
// ==========================================================
pipeline {
    // Executa em qualquer agente disponivel (aqui: o proprio Jenkins)
    agent any

    // Variaveis usadas pelos stages
    environment {
        APP_DIR     = 'app-node-crud'   // pasta da aplicacao no repositorio
        APP_HOST    = '192.168.56.3'     // IP privado do app01
        DEPLOY_USER = 'deploy'          // usuario criado pelo provision.sh do app01
        DEPLOY_PATH = '/opt/nodeapp'    // pasta da aplicacao no app01
        SSH_OPTS    = '-o StrictHostKeyChecking=accept-new'
    }

    stages {
        // 1. Baixa o codigo do GitHub (mesmo repositorio configurado no job)
        stage('Checkout') {
            steps {
                checkout scm
                sh 'git log --oneline -3'
            }
        }

        // 2. Instala as dependencias declaradas no package.json
        stage('Build') {
            steps {
                dir("${APP_DIR}") {
                    sh 'node --version && npm --version'
                    sh 'npm install'
                }
            }
        }

        // 3. Executa os testes automatizados (node --test)
        stage('Test') {
            steps {
                dir("${APP_DIR}") {
                    sh 'npm test'
                }
            }
        }

        // 4. Copia a aplicacao para o app01 e reinicia o servico
        stage('Deploy') {
            steps {
                dir("${APP_DIR}") {
                    sh '''
                        rsync -az --delete \
                          --exclude data/ --exclude .scannerwork/ \
                          -e "ssh ${SSH_OPTS}" \
                          ./ ${DEPLOY_USER}@${APP_HOST}:${DEPLOY_PATH}/
                        ssh ${SSH_OPTS} ${DEPLOY_USER}@${APP_HOST} \
                          "sudo /usr/bin/systemctl restart nodeapp.service"
                    '''
                }
            }
        }

        // 5. Confere se a aplicacao respondeu depois do deploy
        stage('Health check') {
            steps {
                sh '''
                    for tentativa in $(seq 1 10); do
                        if curl -fsS http://${APP_HOST}:3000/api/health; then
                            echo ""
                            echo "Aplicacao no ar!"
                            exit 0
                        fi
                        sleep 3
                    done
                    echo "Aplicacao nao respondeu"
                    exit 1
                '''
            }
        }
    }

    // Mensagens no final da execucao
    post {
        success { echo 'Pipeline concluido: build, testes e deploy OK.' }
        failure { echo 'Pipeline falhou: veja o log do stage em vermelho.' }
    }
}
