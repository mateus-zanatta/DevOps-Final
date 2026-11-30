#!/usr/bin/env bash

# ======================================================
# LABORATORIO DE FUNDAMENTOS DE DEVOPS
# SERVIDOR: APP01
# SISTEMA: ROCKY LINUX 9
#
# Responsabilidades:
# - Preparar servidor de aplicacao
# - Instalar Node.js e npm
# - Criar usuario de deploy
# - Configurar SSH
# - Configurar servico systemd
# - Preparar aplicacao demonstrativa
# - Configurar firewall
# ======================================================

# Encerra o script se ocorrer erro.
set -euo pipefail

echo "======================================="
echo " INICIANDO PROVISIONAMENTO APP01"
echo "======================================="

# ------------------------------------------------------
# 1. ATUALIZAR SISTEMA
# ------------------------------------------------------

echo "[1] Atualizando Rocky Linux..."

dnf update -y --nobest --exclude='kernel*' --exclude='kmod-kvdo'   # sem kernel novo: os Guest Additions do VirtualBox continuam funcionando (pastas compartilhadas)

# ------------------------------------------------------
# 2. INSTALAR DEPENDENCIAS
# ------------------------------------------------------

echo "[2] Instalando ferramentas..."

dnf install -y \
  git \
  wget \
  curl \
  vim \
  nano \
  rsync \
  tar \
  iproute \
  iputils \
  net-tools \
  openssh-server \
  openssh-clients \
  firewalld \
  sudo

# ------------------------------------------------------
# 3. CONFIGURAR HOSTNAME
# ------------------------------------------------------

echo "[3] Configurando hostname..."

hostnamectl set-hostname app01

# Adiciona resolucao local de nomes.
if ! grep -q "jenkins.lab.local" /etc/hosts; then
  echo "192.168.56.6 jenkins.lab.local jenkins" \
    >> /etc/hosts
fi

if ! grep -q "app01.lab.local" /etc/hosts; then
  echo "192.168.56.3 app01.lab.local app01" \
    >> /etc/hosts
fi

# ------------------------------------------------------
# 4. INSTALAR NODE.JS
# ------------------------------------------------------

echo "[4] Instalando Node.js 22..."

# Habilita modulo Node.js 22 no Rocky Linux 9.
dnf module enable -y nodejs:22

# Instala o runtime e gerenciador npm.
dnf install -y nodejs npm

# Verifica versoes.
node --version
npm --version

# ------------------------------------------------------
# 5. CRIAR USUARIO DE DEPLOY
# ------------------------------------------------------

echo "[5] Criando usuario deploy..."

# Cria o usuario somente se nao existir.
if ! id deploy &>/dev/null; then
  useradd -m -s /bin/bash deploy
fi

# O usuario deploy sera utilizado pelo Jenkins
# para publicar novas versoes da aplicacao.

# ------------------------------------------------------
# 6. CONFIGURAR ACESSO SSH
# ------------------------------------------------------

echo "[6] Configurando autenticacao SSH..."

# Cria a pasta SSH do usuario deploy.
install -d -m 700 -o deploy -g deploy \
  /home/deploy/.ssh

# Recebe a chave publica gerada pelo Jenkins.
# Por isso, Jenkins deve ser provisionado primeiro.
if [ ! -s /lab-shared/jenkins_deploy.pub ]; then
  echo "ERRO: Chave publica do Jenkins nao encontrada."
  echo "Provisione a VM Jenkins primeiro."
  exit 1
fi

# Autoriza a chave publica do Jenkins.
install -m 600 -o deploy -g deploy \
  /lab-shared/jenkins_deploy.pub \
  /home/deploy/.ssh/authorized_keys

# Garante que SSH esteja habilitado.
systemctl enable --now sshd

# ------------------------------------------------------
# 7. CRIAR DIRETORIO DA APLICACAO
# ------------------------------------------------------

echo "[7] Preparando diretorio da aplicacao..."

# Local em que a aplicacao sera instalada.
mkdir -p /opt/nodeapp

# Permite ao usuario deploy atualizar os arquivos.
chown -R deploy:deploy /opt/nodeapp

# ------------------------------------------------------
# 8. CRIAR APLICACAO DE DEMONSTRACAO
# ------------------------------------------------------

echo "[8] Preparando aplicacao Node.js..."

# Cria a aplicacao somente se ainda nao existir.
# Assim, novos provisionamentos nao substituem
# o codigo implantado posteriormente pelo Jenkins.
if [ ! -f /opt/nodeapp/server.js ]; then

cat > /opt/nodeapp/server.js <<'EOF'
const http = require('node:http');

const server = http.createServer((req, res) => {

  res.setHeader('Content-Type', 'application/json');

  if (req.url === '/health') {
    res.end(JSON.stringify({
      status: 'ok',
      servidor: 'app01'
    }));
    return;
  }

  res.end(JSON.stringify({
    mensagem: 'Aplicacao DevOps funcionando!',
    servidor: 'app01'
  }));
});

server.listen(3000, '0.0.0.0', () => {
  console.log('Servidor iniciado na porta 3000');
});
EOF

fi

# Cria o package.json inicial.
if [ ! -f /opt/nodeapp/package.json ]; then

cat > /opt/nodeapp/package.json <<'EOF'
{
  "name": "lab-jenkins",
  "version": "1.0.0",
  "private": true,
  "description": "Aplicacao demonstrativa DevOps",
  "main": "server.js",
  "scripts": {
    "start": "node server.js"
  }
}
EOF

fi

# Garante propriedade correta dos arquivos.
chown -R deploy:deploy /opt/nodeapp

# ------------------------------------------------------
# 9. CRIAR SERVICO SYSTEMD
# ------------------------------------------------------

echo "[9] Configurando servico nodeapp..."

# Define como a aplicacao Node.js sera executada.
cat > /etc/systemd/system/nodeapp.service <<'EOF'
[Unit]
Description=Aplicacao Node.js - Laboratorio DevOps
After=network.target

[Service]
Type=simple
User=deploy
Group=deploy
WorkingDirectory=/opt/nodeapp
ExecStart=/usr/bin/node /opt/nodeapp/server.js

# Reinicia a aplicacao caso o processo falhe.
Restart=on-failure
RestartSec=5

# Variaveis do ambiente de execucao.
Environment=NODE_ENV=production
Environment=PORT=3000

[Install]
WantedBy=multi-user.target
EOF

# Recarrega as definicoes do systemd.
systemctl daemon-reload

# Inicia automaticamente junto com o servidor.
systemctl enable --now nodeapp

# ------------------------------------------------------
# 10. AUTORIZAR REINICIO DO SERVICO VIA DEPLOY
# ------------------------------------------------------

echo "[10] Configurando permissao de deploy..."

# Permite ao usuario deploy reiniciar somente
# o servico nodeapp, sem senha de sudo.
cat > /etc/sudoers.d/deploy-nodeapp <<'EOF'
deploy ALL=(root) NOPASSWD: /usr/bin/systemctl restart nodeapp.service
EOF

# Protege as permissoes do arquivo.
chmod 440 /etc/sudoers.d/deploy-nodeapp

# Verifica a sintaxe antes de prosseguir.
visudo -cf /etc/sudoers.d/deploy-nodeapp

# ------------------------------------------------------
# 11. CONFIGURAR FIREWALL
# ------------------------------------------------------

echo "[11] Configurando firewall..."

systemctl enable --now firewalld

# Libera SSH e acesso HTTP na porta 3000.
firewall-cmd --permanent --add-service=ssh
firewall-cmd --permanent --add-port=3000/tcp

# Aplica regras.
firewall-cmd --reload

# ------------------------------------------------------
# 12. VALIDAR SERVICOS
# ------------------------------------------------------

echo "[12] Verificando servicos..."

# Confirma o funcionamento do Node.js.
node --version
npm --version

# Confirma SSH e aplicacao ativos.
systemctl is-active --quiet sshd
systemctl is-active --quiet nodeapp

# Verifica se a aplicacao responde.
curl --fail --silent --show-error \
  http://localhost:3000/health

echo

echo "======================================="
echo " PROVISIONAMENTO APP01 CONCLUIDO"
echo "======================================="

echo "Aplicacao: http://localhost:3000"
echo "SSH: usuario deploy"
echo "Diretorio: /opt/nodeapp"
echo "Servico: nodeapp.service"
