#!/usr/bin/env bash
# PROVISIONAMENTO DO app01 (managed host do Ansible)
set -e
echo "==========================="
echo "Atualizacao do sistema"
echo "==========================="
sudo dnf update -y --exclude='kernel*'   # sem kernel novo: os Guest Additions do VirtualBox continuam funcionando (pastas compartilhadas)
echo "==========================="
echo "Instalacao de dependencias"
echo "==========================="
sudo dnf install -y vim wget curl net-tools git python3
echo "==========================="
echo "Remove duplicatas e adiciona os hosts"
echo "==========================="
sudo sed -i '/192.168.56.2 control-node/d' /etc/hosts
sudo sed -i '/192.168.56.3 app01/d' /etc/hosts
sudo sed -i '/192.168.56.4 db01/d' /etc/hosts
sudo sed -i '/127\.0\.1\.1.*app01/d' /etc/hosts
sudo tee -a /etc/hosts > /dev/null <<EOT
192.168.56.2 control-node
192.168.56.3 app01
192.168.56.4 db01
EOT
echo "==========================="
echo "Configuracao de chave publica do control-node"
echo "==========================="
if [ ! -s /lab-shared/control-node.pub ]; then
  echo "ERRO: chave publica do control-node nao encontrada."
  echo "Suba o control-node primeiro e depois rode: vagrant provision"
  exit 1
fi
# Adiciona a chave somente se ainda nao estiver autorizada
grep -qxF "$(cat /lab-shared/control-node.pub)" /home/vagrant/.ssh/authorized_keys || \
  cat /lab-shared/control-node.pub >> /home/vagrant/.ssh/authorized_keys
echo "==========================="
echo "Teste de hosts e versao do Python"
echo "==========================="
grep -E 'control-node|app01|db01' /etc/hosts
python3 --version
