#!/usr/bin/env bash

# ==========================================================
# FUNDAMENTOS DE DEVOPS
# LABORATÓRIO: SONARQUBE + SONARSCANNER
# SISTEMA OPERACIONAL: ROCKY LINUX 9
#
# OBJETIVO:
# Automatizar a instalação e configuração do SonarQube
# e SonarScanner em uma máquina virtual Vagrant.
#
# TECNOLOGIAS:
# - Vagrant
# - Oracle VirtualBox
# - Rocky Linux 9
# - Java OpenJDK 21
# - SonarQube Community Build
# - SonarScanner CLI
# - systemd
#
# ==========================================================


# ==========================================================
# ETAPA 1 - CONFIGURAÇÕES INICIAIS
# ==========================================================

# Interrompe a execução em caso de erro (-e).
# Trata variáveis não definidas como erro (-u).
# Detecta falhas em comandos conectados por pipes.
set -euo pipefail

echo "=========================================="
echo " INSTALAÇÃO DO SONARQUBE"
echo " Rocky Linux 9"
echo "=========================================="


# ==========================================================
# ETAPA 2 - DEFINIÇÃO DAS VARIÁVEIS
# ==========================================================

# As variáveis evitam repetir valores no código.
#
# Para atualizar o SonarQube futuramente, basta
# alterar a versão e utilizar o ZIP correspondente.
#
# SONAR_VERSION: versão do servidor SonarQube.
# SONAR_ZIP: nome do arquivo compactado.
# SONAR_URL: endereço oficial de download.
# SONAR_HOME: diretório de instalação no Linux.
# SONAR_USER: usuário responsável pelo serviço.

SONAR_VERSION="26.11.0.134175"

SONAR_ZIP="sonarqube-${SONAR_VERSION}.zip"

SONAR_URL="https://binaries.sonarsource.com/Distribution/sonarqube/${SONAR_ZIP}"

SONAR_HOME="/opt/sonarqube"

SONAR_USER="sonar"


# Variáveis utilizadas pelo SonarScanner CLI.
#
# O SonarScanner é responsável por analisar o código
# e enviar os resultados para o servidor SonarQube.

SCANNER_VERSION="8.3.1.16491"

SCANNER_ZIP="sonar-scanner-cli-${SCANNER_VERSION}-linux-x64.zip"

SCANNER_URL="https://binaries.sonarsource.com/Distribution/sonar-scanner-cli/${SCANNER_ZIP}"

SCANNER_HOME="/opt/sonar-scanner"


# Por segurança, o script não remove uma instalação
# anterior automaticamente.
#
# Para permitir uma reinstalação destrutiva:
# RESET_SONAR=1
#
# ATENÇÃO:
# A remoção pode excluir dados do banco H2,
# configurações e projetos do laboratório.

RESET_SONAR="${RESET_SONAR:-0}"


# ==========================================================
# ETAPA 3 - ATUALIZAÇÃO DO SISTEMA OPERACIONAL
# ==========================================================

# O DNF é o gerenciador de pacotes do Rocky Linux.
#
# update:
# Atualiza os pacotes instalados.
#
# -y:
# Responde automaticamente "sim" às confirmações.

echo "Atualizando pacotes do sistema..."

dnf update -y --nobest --exclude='kernel*' --exclude='kmod-kvdo'  # sem kernel novo: os Guest Additions do VirtualBox continuam funcionando (pastas compartilhadas)


# ==========================================================
# ETAPA 4 - INSTALAÇÃO DAS DEPENDÊNCIAS
# ==========================================================

# wget:
# Realiza downloads de arquivos pela rede.
#
# unzip:
# Extrai arquivos compactados no formato ZIP.
#
# java-21-openjdk:
# Ambiente de execução Java.
#
# java-21-openjdk-devel:
# JDK completo, necessário para o SonarQube.
#
# fontconfig:
# Biblioteca para gerenciamento de fontes.
#
# tar:
# Ferramenta para arquivos compactados.
#
# net-tools:
# Ferramentas clássicas de diagnóstico de rede.

echo "Instalando dependências..."

dnf install -y \
  git \
  wget \
  unzip \
  java-21-openjdk \
  java-21-openjdk-devel \
  fontconfig \
  tar \
  net-tools


# Verifica se o Java está funcionando.
#
# O SonarQube 26.11 suporta JDK 21 e 25.
# Neste laboratório utilizaremos Java 21.

echo "Verificando versão do Java..."

java -version


# ==========================================================
# ETAPA 5 - CRIAÇÃO DO USUÁRIO SONAR
# ==========================================================

# Por segurança, o SonarQube não deve ser
# executado com o usuário root.
#
# id:
# Verifica se o usuário já existe.
#
# useradd:
# Cria um usuário no Linux.
#
# --system:
# Cria uma conta de sistema.
#
# --no-create-home:
# Não cria um diretório pessoal.
#
# --shell /sbin/nologin:
# Impede login interativo com essa conta.

echo "Verificando usuário sonar..."

if ! id "${SONAR_USER}" &>/dev/null; then

  echo "Criando usuário sonar..."

  useradd \
    --system \
    --no-create-home \
    --shell /sbin/nologin \
    "${SONAR_USER}"

else

  echo "Usuário sonar já existe."

fi


# ==========================================================
# ETAPA 6 - CONFIGURAÇÕES DO KERNEL LINUX
# ==========================================================

# O SonarQube utiliza internamente um mecanismo
# de busca baseado no Elasticsearch.
#
# Esse mecanismo exige alguns parâmetros do kernel.
#
# vm.max_map_count:
# Quantidade máxima de áreas de memória mapeadas.
#
# fs.file-max:
# Limite global de arquivos abertos pelo sistema.
#
# /etc/sysctl.d/:
# Diretório utilizado para configurações persistentes
# de parâmetros do kernel Linux.
#
# sysctl --system:
# Aplica as configurações do kernel.

echo "Configurando parâmetros do kernel..."

cat > /etc/sysctl.d/99-sonarqube.conf <<EOF
vm.max_map_count=524288
fs.file-max=131072
EOF

sysctl --system


# ==========================================================
# ETAPA 7 - LIMITES DO USUÁRIO SONAR
# ==========================================================

# O Linux possui limites para o uso de recursos.
#
# nofile:
# Número máximo de descritores de arquivos abertos.
#
# nproc:
# Limite de processos/tarefas do usuário.
#
# Esses valores são importantes para o mecanismo
# de busca e os processos Java do SonarQube.
#
# Os limites também serão configurados diretamente
# no serviço systemd.

echo "Configurando limites do usuário sonar..."

cat > /etc/security/limits.d/99-sonarqube.conf <<EOF
sonar   -   nofile   131072
sonar   -   nproc    8192
EOF


# ==========================================================
# ETAPA 8 - DOWNLOAD E INSTALAÇÃO DO SONARQUBE
# ==========================================================

# Antes de instalar, verificamos se já existe
# uma instalação no diretório /opt/sonarqube.
#
# Se RESET_SONAR não for igual a 1,
# interrompemos para preservar os dados.

if [ -e "${SONAR_HOME}" ]; then

  if [ "${RESET_SONAR}" != "1" ]; then

    echo "ATENÇÃO: SonarQube já está instalado!"
    echo "Diretório: ${SONAR_HOME}"
    echo "Instalação preservada."
    echo "Para reinstalar, utilize RESET_SONAR=1."
    exit 1

  fi

  echo "Reinstalação destrutiva autorizada."

  # Para o serviço antes de remover arquivos.
  systemctl stop sonar 2>/dev/null || true

  # Remove a instalação anterior.
  # ATENÇÃO: este comando apaga o diretório.
  rm -rf "${SONAR_HOME}"

fi


# /tmp:
# Diretório utilizado para arquivos temporários.

echo "Acessando diretório temporário..."

cd /tmp


# Realiza o download do pacote oficial.
#
# -O:
# Define o nome do arquivo de destino.
#
# Se o arquivo já existir, será reutilizado.
# Caso esteja corrompido, o script interrompe.

echo "Baixando SonarQube ${SONAR_VERSION}..."

if [ ! -f "${SONAR_ZIP}" ]; then

  wget -O "${SONAR_ZIP}" "${SONAR_URL}"

fi


# Valida se o arquivo ZIP pode ser lido.
#
# unzip -tq:
# Testa a integridade do arquivo compactado.

echo "Validando arquivo ZIP..."

unzip -tq "${SONAR_ZIP}" >/dev/null


# Extrai o pacote para o diretório /opt.
#
# -q:
# Modo silencioso, reduz informações no terminal.

echo "Extraindo SonarQube..."

unzip -q "${SONAR_ZIP}" -d /opt/


# O arquivo ZIP cria um diretório com a versão.
#
# Exemplo:
# /opt/sonarqube-26.11.0.134175
#
# Renomeamos para:
# /opt/sonarqube
#
# Assim, o caminho não depende da versão instalada.

echo "Renomeando diretório do SonarQube..."

mv "/opt/sonarqube-${SONAR_VERSION}" "${SONAR_HOME}"


# chown:
# Altera o proprietário dos arquivos.
#
# -R:
# Aplica a alteração recursivamente.
#
# sonar:sonar:
# Usuário e grupo responsáveis pelos arquivos.

echo "Configurando permissões..."

chown -R "${SONAR_USER}:${SONAR_USER}" "${SONAR_HOME}"


# ==========================================================
# ETAPA 9 - CONFIGURAÇÃO DA INTERFACE WEB
# ==========================================================

# O arquivo sonar.properties contém configurações
# do servidor SonarQube.
#
# sonar.web.host=0.0.0.0:
# Permite conexões pelas interfaces de rede da VM.
#
# sonar.web.port=9000:
# Define a porta utilizada pela interface web.
#
# Essa configuração permite o acesso através
# do encaminhamento de porta do Vagrant.
#
# IMPORTANTE:
# A interface utiliza HTTP neste laboratório.
# Não exponha a porta diretamente à internet.

echo "Configurando interface web..."

cat >> "${SONAR_HOME}/conf/sonar.properties" <<EOF

# ==================================================
# CONFIGURAÇÕES DO LABORATÓRIO DEVOPS
# ==================================================

sonar.web.host=0.0.0.0
sonar.web.port=9000

EOF


# ==========================================================
# ETAPA 10 - CRIAÇÃO DO SERVIÇO SYSTEMD
# ==========================================================

# O systemd é o gerenciador de serviços do Rocky Linux.
#
# Ele permite:
# - Iniciar o SonarQube;
# - Parar o SonarQube;
# - Reiniciar automaticamente após uma falha;
# - Iniciar o serviço durante o boot;
# - Consultar status e logs.
#
# O SonarQube é executado por uma aplicação Java.
#
# Localizamos o arquivo JAR automaticamente,
# pois o nome contém a versão do SonarQube.

echo "Localizando aplicação Java do SonarQube..."

SONAR_APP_JAR=$(find "${SONAR_HOME}/lib" \
  -maxdepth 1 \
  -name 'sonar-application-*.jar' \
  -print -quit)


# Verifica se o arquivo JAR foi encontrado.

if [ -z "${SONAR_APP_JAR}" ]; then

  echo "ERRO: JAR principal do SonarQube não encontrado."
  exit 1

fi

echo "Aplicação localizada: ${SONAR_APP_JAR}"


# ==========================================================
# CRIAÇÃO DO ARQUIVO sonar.service
# ==========================================================

# O operador > cria ou sobrescreve um arquivo.
#
# <<EOF inicia um documento HEREDOC.
#
# Todas as linhas até o EOF final serão gravadas
# no arquivo /etc/systemd/system/sonar.service.
#
# As variáveis Bash são substituídas pelos valores
# definidos anteriormente.

echo "Criando serviço systemd..."

cat > /etc/systemd/system/sonar.service <<EOF

# ==================================================
# IDENTIFICAÇÃO E DEPENDÊNCIAS DO SERVIÇO
# ==================================================

[Unit]

# Descrição apresentada pelo systemctl.
Description=SonarQube Server

# Inicia o serviço após o alvo básico de rede.
After=network.target


# ==================================================
# CONFIGURAÇÃO DA EXECUÇÃO
# ==================================================

[Service]

# O processo Java permanece em primeiro plano.
# O systemd acompanha diretamente sua execução.
Type=simple

# Executa o SonarQube com usuário não privilegiado.
User=sonar

# Grupo utilizado pelo processo.
Group=sonar

# Diretório principal da aplicação.
WorkingDirectory=${SONAR_HOME}


# ==================================================
# INICIALIZAÇÃO DA APLICAÇÃO JAVA
# ==================================================

# /usr/bin/java:
# Executável Java do sistema.
#
# -Xms32m:
# Memória heap inicial do processo principal.
#
# -Xmx32m:
# Memória heap máxima do processo principal.
#
# Esses valores são para o processo inicial,
# não representam toda a memória do SonarQube.
#
# -Djava.net.preferIPv4Stack=true:
# Solicita preferência pela pilha IPv4.
#
# -jar:
# Executa o arquivo JAR da aplicação.

ExecStart=/usr/bin/java -Xms32m -Xmx32m -Djava.net.preferIPv4Stack=true -jar ${SONAR_APP_JAR}


# ==================================================
# REINICIALIZAÇÃO AUTOMÁTICA
# ==================================================

# Reinicia o serviço após uma falha ou saída
# inesperada, conforme as regras do systemd.
Restart=always

# Aguarda 10 segundos antes de reiniciar.
RestartSec=10

# Considera o código 143 como saída normal.
SuccessExitStatus=143


# ==================================================
# LIMITES DE RECURSOS
# ==================================================

# Limite de descritores de arquivos.
LimitNOFILE=131072

# Limite de processos/tarefas.
LimitNPROC=8192


# ==================================================
# TEMPOS DE INICIALIZAÇÃO E ENCERRAMENTO
# ==================================================

# Timeout para operações de inicialização aplicáveis.
# Em Type=simple, não espera a interface ficar pronta.
TimeoutStartSec=300

# Tempo máximo para encerramento normal.
TimeoutStopSec=120


# ==================================================
# REGISTRO DE LOGS
# ==================================================

# Encaminha a saída padrão para o journal.
#
# Consulta:
# journalctl -u sonar -f
StandardOutput=journal


# ==================================================
# INICIALIZAÇÃO DURANTE O BOOT
# ==================================================

[Install]

# Permite habilitar o serviço para iniciar
# automaticamente no modo multiusuário.
WantedBy=multi-user.target

EOF


# ==========================================================
# ATUALIZAÇÃO DO GERENCIADOR SYSTEMD
# ==========================================================

# systemctl daemon-reload:
# Faz o systemd reler os arquivos dos serviços.
#
# systemctl enable:
# Habilita a inicialização durante o boot.
#
# systemctl start:
# Inicia o serviço imediatamente.

echo "Recarregando systemd..."

systemctl daemon-reload

echo "Habilitando SonarQube..."

systemctl enable sonar

echo "Iniciando SonarQube..."

systemctl start sonar


# ==========================================================
# CONFIGURAÇÃO DO FIREWALL
# ==========================================================

# O firewalld controla conexões permitidas na VM.
#
# Verificamos se o serviço está ativo.
#
# Se estiver ativo, liberamos a porta TCP 9000.
#
# --permanent:
# Mantém a regra após reinicializações.
#
# --reload:
# Recarrega as regras configuradas.
#
# ATENÇÃO:
# A porta será liberada na VM para acesso pela rede.
# Utilize somente em ambiente de laboratório isolado.

echo "Verificando firewall..."

if systemctl is-active --quiet firewalld; then

  echo "Liberando porta 9000/tcp..."

  firewall-cmd --permanent --add-port=9000/tcp

  firewall-cmd --reload

else

  echo "Firewalld não está ativo."

fi


# ==========================================================
# ETAPA 11 - INSTALAÇÃO DO SONARSCANNER CLI
# ==========================================================

# SonarScanner CLI:
# Ferramenta de linha de comando utilizada para
# analisar o código-fonte de projetos.
#
# O scanner executa a análise e envia seus
# resultados ao servidor SonarQube.
#
# Exemplo de fluxo:
#
# Código -> SonarScanner -> SonarQube -> Dashboard
#
# SonarScanner e SonarQube são componentes diferentes.
# O servidor disponibiliza a interface e processa
# os relatórios enviados pelo scanner.

echo "=========================================="
echo " INSTALAÇÃO DO SONARSCANNER CLI"
echo "=========================================="

cd /tmp


# Realiza o download da versão selecionada.

echo "Baixando SonarScanner ${SCANNER_VERSION}..."

if [ ! -f "${SCANNER_ZIP}" ]; then

  wget -O "${SCANNER_ZIP}" "${SCANNER_URL}"

fi


# Verifica se o arquivo está íntegro.

echo "Validando arquivo ZIP..."

unzip -tq "${SCANNER_ZIP}" >/dev/null


# Remove somente a instalação anterior
# do SonarScanner CLI, se existir.
#
# O scanner não armazena os projetos do servidor.

echo "Removendo instalação anterior do scanner..."

rm -rf "${SCANNER_HOME}"


# Extrai o pacote para /opt.

echo "Extraindo SonarScanner..."

unzip -q "${SCANNER_ZIP}" -d /opt/


# Renomeia o diretório para um caminho fixo.
#
# Exemplo:
# /opt/sonar-scanner

echo "Renomeando diretório..."

mv "/opt/sonar-scanner-${SCANNER_VERSION}-linux-x64" \
   "${SCANNER_HOME}"


# Configura o proprietário do diretório.

echo "Ajustando permissões..."

chown -R "${SONAR_USER}:${SONAR_USER}" "${SCANNER_HOME}"


# ==========================================================
# CONFIGURAÇÃO DA VARIÁVEL PATH
# ==========================================================

# PATH:
# Variável de ambiente que informa ao Linux
# onde procurar comandos executáveis.
#
# /etc/profile.d/:
# Diretório de scripts de inicialização do shell.
#
# Ao adicionar o SonarScanner ao PATH,
# será possível executar:
#
# sonar-scanner
#
# Sem informar seu caminho completo.

echo "Adicionando SonarScanner ao PATH..."

cat > /etc/profile.d/sonar-scanner.sh <<EOF
export PATH=\$PATH:${SCANNER_HOME}/bin
EOF

chmod 644 /etc/profile.d/sonar-scanner.sh


# ==========================================================
# CRIAÇÃO DO LINK SIMBÓLICO
# ==========================================================

# ln:
# Cria links entre arquivos.
#
# -s:
# Cria um link simbólico.
#
# -f:
# Substitui um link anterior no destino.
#
# /usr/local/bin:
# Diretório geralmente presente no PATH.
#
# O link permite executar o SonarScanner
# globalmente, sem informar o caminho completo.

echo "Criando link simbólico..."

ln -sf "${SCANNER_HOME}/bin/sonar-scanner" \
  /usr/local/bin/sonar-scanner


# ==========================================================
# ETAPA 12 - VALIDAÇÃO DA INSTALAÇÃO
# ==========================================================

# Verifica se o executável do scanner funciona.
#
# --version:
# Mostra a versão instalada.
#
# O scanner pode utilizar um Java incorporado,
# diferente do Java utilizado pelo servidor.

echo "Verificando instalação do SonarScanner..."

# Caminho completo: o provisionamento roda como root (sudo), e o
# PATH seguro do sudo no Rocky Linux nao inclui /usr/local/bin.
# Para o usuario vagrant, o comando "sonar-scanner" funciona normal.
"${SCANNER_HOME}/bin/sonar-scanner" --version


# Exibe se o serviço do SonarQube está ativo.
#
# systemctl is-active:
# Verifica o estado do serviço.
#
# IMPORTANTE:
# Um serviço ativo ainda pode estar inicializando.
# Para confirmar que o servidor está pronto,
# consulte a API ou abra a interface web.

echo "Verificando serviço SonarQube..."

systemctl is-active sonar || true
# ==========================================================
# CONFIGURAÇÃO GLOBAL DO SONARSCANNER
# ==========================================================

# SONAR_HOST_URL:
# Variável de ambiente que define o endereço do servidor
# SonarQube para onde o SonarScanner enviará as análises.
#
# Como o SonarScanner e o SonarQube estão instalados
# na mesma VM, utilizamos localhost.
#
# Porta 9000:
# Porta padrão da interface web e API do SonarQube.
#
# /etc/profile.d/:
# Diretório de scripts carregados durante a
# inicialização de sessões de shell compatíveis.
#
# Dessa forma, o endereço estará disponível para
# os usuários que iniciarem uma nova sessão.

echo "Configurando endereço global do SonarQube..."

cat > /etc/profile.d/sonarqube.sh <<'EOF'
export SONAR_HOST_URL="http://localhost:9000"
EOF

chmod 644 /etc/profile.d/sonarqube.sh

echo "Variável SONAR_HOST_URL configurada."

# ==========================================================
# RESUMO FINAL
# ==========================================================

echo ""
echo "=========================================="
echo " INSTALAÇÃO FINALIZADA"
echo "=========================================="

echo ""
echo "SonarQube:"
echo "Versão: ${SONAR_VERSION}"

echo ""
echo "SonarScanner:"
echo "Versão: ${SCANNER_VERSION}"

echo ""
echo "Interface web:"
echo "http://127.0.0.1:9000"

echo ""
echo "Verificar status do SonarQube:"
echo "sudo systemctl status sonar"

echo ""
echo "Consultar logs do serviço:"
echo "sudo journalctl -u sonar -f"

echo ""
echo "Consultar logs da aplicação:"
echo "sudo tail -f /opt/sonarqube/logs/sonar.log"
echo "sudo tail -f /opt/sonarqube/logs/web.log"
echo "sudo tail -f /opt/sonarqube/logs/es.log"

echo ""
echo "Testar disponibilidade da API:"
echo "curl http://localhost:9000/api/system/status"

echo ""
echo "Verificar SonarScanner:"
echo "sonar-scanner --version"

echo ""
echo "=========================================="
echo " LABORATÓRIO FUNDAMENTOS DE DEVOPS"
echo "=========================================="
