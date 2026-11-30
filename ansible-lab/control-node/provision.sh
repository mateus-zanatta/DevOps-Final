#!/usr/bin/env bash
# PROVISIONAMENTO DO CONTROL-NODE
set -e

echo "=== Atualizacao da maquina ==="
sudo dnf update -y --exclude='kernel*'   # sem kernel novo: os Guest Additions do VirtualBox continuam funcionando (pastas compartilhadas)

echo "=== Pacotes basicos (epel = pacotes extras para o dnf) ==="
sudo dnf install -y epel-release
sudo dnf install -y git vim wget curl unzip net-tools python3

echo "=== Instalacao do Ansible ==="
sudo dnf install -y ansible

echo "=== Configuracao de hosts (remove duplicatas e adiciona) ==="
sudo sed -i '/127\.0\.1\.1.*control-node/d' /etc/hosts
sudo sed -i '/192.168.56.2 control-node/d' /etc/hosts
sudo sed -i '/192.168.56.3 app01/d' /etc/hosts
sudo sed -i '/192.168.56.4 db01/d' /etc/hosts
sudo tee -a /etc/hosts > /dev/null <<EOT
192.168.56.2 control-node
192.168.56.3 app01
192.168.56.4 db01
EOT

echo "=== Chave SSH do usuario vagrant (usada pelo Ansible) ==="
# Gera a chave somente se ainda nao existir
if [ ! -f /home/vagrant/.ssh/id_ed25519 ]; then
  sudo -u vagrant ssh-keygen -t ed25519 -N "" -f /home/vagrant/.ssh/id_ed25519 -C "vagrant@control-node"
fi
# Publica SOMENTE a chave publica na pasta compartilhada
cp /home/vagrant/.ssh/id_ed25519.pub /lab-shared/control-node.pub

echo "=== Configuracao do Ansible na HOME ==="
# /vagrant e "world writable"; o Ansible ignora ansible.cfg nessa pasta
cp /vagrant/ansible/.ansible.cfg /home/vagrant/.ansible.cfg
chown vagrant:vagrant /home/vagrant/.ansible.cfg

echo "=== Colecoes usadas pelos playbooks ==="
sudo -u vagrant ansible-galaxy collection install community.mysql ansible.posix || true

grep -E 'control-node|app01|db01' /etc/hosts
ansible --version
python3 --version
echo "control-node pronto. Agora suba o db01 e o app01."
