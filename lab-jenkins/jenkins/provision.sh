#!/usr/bin/env bash

# ==========================================================
# UNIDADE CURRICULAR: FUNDAMENTOS DE DEVOPS
# LABORATORIO: JENKINS CI/CD
# SERVIDOR: jenkins
# ENDERECO IP: 192.168.56.6
# SISTEMA OPERACIONAL: ROCKY LINUX 9
#
# OBJETIVO:
# Automatizar a instalacao e configuracao do ambiente
# Jenkins, utilizando o Vagrant para provisionamento.
#
# TECNOLOGIAS:
# - Java 21
# - Jenkins LTS
# - Git
# - Node.js e npm
# - OpenSSH
# - FirewallD
# ==========================================================

# ----------------------------------------------------------
# 0. CONTROLE DE ERROS
# ----------------------------------------------------------

# -e: encerra quando um comando falha
# -u: impede uso de variaveis nao definidas
# -o pipefail: detecta falhas em pipelines de comandos

set -euo pipefail

echo "=========================================="
echo " INICIANDO PROVISIONAMENTO DO JENKINS"
echo "=========================================="


# ----------------------------------------------------------
# 1. ATUALIZACAO DO SISTEMA OPERACIONAL
# ----------------------------------------------------------

echo "[1] Atualizando pacotes do Rocky Linux 9..."

# Atualiza os pacotes instalados.
dnf update -y --nobest --exclude='kernel*' --exclude='kmod-kvdo'   # sem kernel novo: os Guest Additions do VirtualBox continuam funcionando (pastas compartilhadas)


# ----------------------------------------------------------
# 2. INSTALACAO DAS DEPENDENCIAS
# ----------------------------------------------------------

echo "[2] Instalando dependencias..."

# Ferramentas para downloads, Git, administracao
# Linux, gerenciamento de rede e acesso SSH.

dnf install -y \
    wget \
    curl \
    git \
    vim \
    nano \
    tar \
    unzip \
    fontconfig \
    net-tools \
    iproute \
    iputils \
    rsync \
    openssh-clients \
    firewalld \
    ca-certificates

echo "Dependencias instaladas!"


# ----------------------------------------------------------
# 3. CONFIGURACAO DO HOSTNAME
# ----------------------------------------------------------

echo "[3] Configurando hostname..."

# Define o nome da maquina virtual.
hostnamectl set-hostname jenkins

# Registra os enderecos das duas maquinas.
# O grep impede entradas duplicadas.

if ! grep -q "jenkins.lab.local" /etc/hosts; then
    echo "192.168.56.6 jenkins.lab.local jenkins" \
        >> /etc/hosts
fi

if ! grep -q "app01.lab.local" /etc/hosts; then
    echo "192.168.56.3 app01.lab.local app01" \
        >> /etc/hosts
fi


# ----------------------------------------------------------
# 4. INSTALACAO DO JAVA 21
# ----------------------------------------------------------

echo "[4] Instalando Java 21..."

# O Jenkins necessita de Java para executar.
# Instalaremos o runtime e o compilador.

dnf install -y \
    java-21-openjdk \
    java-21-openjdk-devel

# Verifica a instalacao.
java -version

echo "Java 21 instalado!"


# ----------------------------------------------------------
# 5. CONFIGURACAO DO REPOSITORIO JENKINS
# ----------------------------------------------------------

echo "[5] Configurando repositorio Jenkins LTS..."

# Baixa a configuracao oficial do repositorio.
curl -fsSL \
    https://pkg.jenkins.io/rpm-stable/jenkins.repo \
    -o /etc/yum.repos.d/jenkins.repo

# Importa a chave oficial de assinatura de 2026.
# O RPM utiliza essa chave para validar os pacotes.

rpm --import \
    https://pkg.jenkins.io/rpm-stable/jenkins.io-2026.key

# ----------------------------------------------------------
# 5.1. CORRECAO DO CACHE GPG
# ----------------------------------------------------------

echo "Limpando metadados antigos do Jenkins..."

# Remove os metadados em cache do DNF.
dnf clean all

# Remove apenas os diretorios de cache
# pertencentes ao repositorio Jenkins.
# Isso permite uma nova importacao da chave.

find /var/cache/dnf \
    -mindepth 1 \
    -maxdepth 1 \
    -type d \
    -name '*jenkins*' \
    -exec rm -rf -- {} +

# ----------------------------------------------------------
# 5.2. ATUALIZAR REPOSITORIOS
# ----------------------------------------------------------

echo "Atualizando metadados dos repositorios..."

# A opcao -y aceita automaticamente a importacao
# de chaves GPG durante a execucao pelo Vagrant.
#
# A verificacao da assinatura continua habilitada.
# Se a assinatura for realmente invalida,
# o comando falhara por seguranca.

dnf -y makecache --refresh

echo "Repositorio Jenkins configurado!"


# ----------------------------------------------------------
# 6. INSTALACAO DO JENKINS LTS
# ----------------------------------------------------------

echo "[6] Instalando Jenkins LTS..."

# Instala a versao de suporte prolongado.
dnf install -y jenkins

# Verifica se o pacote foi instalado.
rpm -q jenkins

echo "Jenkins instalado!"


# ----------------------------------------------------------
# 7. INSTALACAO DO NODE.JS
# ----------------------------------------------------------

echo "[7] Instalando Node.js e npm..."

# Seleciona o modulo Node.js 22 do AppStream.
# O modulo precisa estar disponivel nos repositorios
# habilitados do Rocky Linux 9.

dnf module enable -y nodejs:22

# Instala o runtime e o npm.
dnf install -y nodejs npm

# Verifica as versoes instaladas.
node --version
npm --version

echo "Node.js instalado!"


# ----------------------------------------------------------
# 8. CONFIGURACAO DA CHAVE SSH DO JENKINS
# ----------------------------------------------------------

echo "[8] Configurando acesso SSH..."

# O Jenkins utiliza uma conta de servico propria.
# Suas chaves ficarao em /var/lib/jenkins/.ssh.

JENKINS_SSH="/var/lib/jenkins/.ssh"

# Cria o diretorio com permissoes restritas.
install -d \
    -m 700 \
    -o jenkins \
    -g jenkins \
    "$JENKINS_SSH"

# Gera a chave ED25519 caso nao exista.
# Isso evita substituir chaves em reexecucoes.

if [ ! -f "$JENKINS_SSH/id_ed25519" ]; then

    runuser -u jenkins -- ssh-keygen \
        -t ed25519 \
        -N "" \
        -f "$JENKINS_SSH/id_ed25519" \
        -C "jenkins-lab"

fi

# Configura o proprietario das chaves.
chown jenkins:jenkins \
    "$JENKINS_SSH/id_ed25519" \
    "$JENKINS_SSH/id_ed25519.pub"

# Somente Jenkins pode ler a chave privada.
chmod 600 "$JENKINS_SSH/id_ed25519"

# A chave publica pode ser distribuida.
chmod 644 "$JENKINS_SSH/id_ed25519.pub"

# ----------------------------------------------------------
# 8.1. COMPARTILHAR SOMENTE A CHAVE PUBLICA
# ----------------------------------------------------------

echo "Publicando chave SSH para App01..."

# Verifica se a pasta foi montada pelo Vagrant.
if [ ! -d /lab-shared ]; then
    echo "ERRO: diretorio /lab-shared nao encontrado."
    echo "Confira synced_folder no Vagrantfile."
    exit 1
fi

# Copia apenas a chave publica.
# A chave privada permanece na VM Jenkins.

cp "$JENKINS_SSH/id_ed25519.pub" \
    /lab-shared/jenkins_deploy.pub

echo "Chave publica compartilhada!"


# ----------------------------------------------------------
# 9. CONFIGURACAO DO FIREWALL
# ----------------------------------------------------------

echo "[9] Configurando firewall..."

# Habilita e inicia o FirewallD.
systemctl enable --now firewalld

# Libera a porta TCP 8080 utilizada pelo Jenkins.
firewall-cmd --permanent --add-port=8080/tcp

# Aplica as alteracoes.
firewall-cmd --reload

# Lista as portas liberadas.
firewall-cmd --list-ports


# ----------------------------------------------------------
# 10. INICIALIZACAO DO JENKINS
# ----------------------------------------------------------

echo "[10] Iniciando Jenkins..."

# Atualiza as definicoes de servicos do systemd.
systemctl daemon-reload

# Habilita Jenkins para iniciar automaticamente
# quando o Rocky Linux for inicializado.
#
# --now inicia o servico imediatamente.

systemctl enable --now jenkins

# Verifica se esta ativo.
systemctl is-active --quiet jenkins

echo "Servico Jenkins iniciado!"


# ----------------------------------------------------------
# 11. VERIFICACAO DOS COMPONENTES
# ----------------------------------------------------------

echo "[11] Verificando ambiente..."

echo "------------------------------------------"
echo "Hostname:"
hostname

echo "------------------------------------------"
echo "Enderecos IP:"
ip -br addr

echo "------------------------------------------"
echo "Java:"
java -version

echo "------------------------------------------"
echo "Git:"
git --version

echo "------------------------------------------"
echo "Node.js:"
node --version

echo "------------------------------------------"
echo "npm:"
npm --version

echo "------------------------------------------"
echo "Jenkins:"
rpm -q jenkins

echo "------------------------------------------"
echo "Status do servico:"
systemctl status jenkins --no-pager


# ----------------------------------------------------------
# 12. SENHA INICIAL DO JENKINS
# ----------------------------------------------------------

echo "[12] Verificando senha inicial..."

# Local da senha inicial criada pelo Jenkins.
PASSWORD_FILE="/var/lib/jenkins/secrets/initialAdminPassword"

# Aguarda a geracao da senha pelo Jenkins.
# Cada tentativa aguarda dois segundos.

for tentativa in $(seq 1 60); do

    if [ -s "$PASSWORD_FILE" ]; then
        echo "Senha inicial gerada."
        echo "Consulte dentro da VM com:"
        echo "sudo cat $PASSWORD_FILE"
        break
    fi

    sleep 2

done

# Caso o Jenkins ainda nao tenha gerado a senha.
if [ ! -s "$PASSWORD_FILE" ]; then

    echo "A senha inicial ainda nao esta disponivel."
    echo "Consulte os logs:"
    echo "sudo journalctl -u jenkins -n 50"

fi


# ----------------------------------------------------------
# 13. CONCLUSAO DO PROVISIONAMENTO
# ----------------------------------------------------------

echo "=========================================="
echo " PROVISIONAMENTO CONCLUIDO!"
echo "=========================================="

echo "Servidor: jenkins"
echo "IP: 192.168.56.6"
echo "Porta: 8080"

echo ""
echo "Acesse pelo Windows:"
echo "http://localhost:8080"

echo ""
echo "Para verificar o servico:"
echo "sudo systemctl status jenkins"

echo ""
echo "Para consultar a senha inicial:"
echo "sudo cat /var/lib/jenkins/secrets/initialAdminPassword"

echo "=========================================="
