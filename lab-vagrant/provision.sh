#!/usr/bin/env bash
# Provisionamento do laboratorio Apache
echo "Instalando o Apache e configurando..."
dnf install -y httpd firewalld           # instala o servidor web e o firewall
mkdir -p /var/www/html
cp -r /vagrant/html/. /var/www/html/     # copia a pagina do projeto
systemctl enable httpd                   # inicia junto com o sistema
systemctl start httpd                    # inicia agora
# liberar porta 80 no firewall
systemctl enable firewalld
systemctl start firewalld
firewall-cmd --permanent --add-service=http
firewall-cmd --reload
echo "Apache pronto: acesse http://localhost:8080 no Windows"
