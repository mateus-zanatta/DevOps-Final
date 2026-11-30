# Mostra todas as VMs do Vagrant e as portas do Windows usadas pelos labs.
# Uso:  .\scripts\status-geral.ps1
vagrant global-status --prune
Write-Host ""
Write-Host "Portas em uso (8080 Apache/Jenkins, 8081 Easy Notes, 9000 Sonar, 3000 app):"
netstat -an | findstr "8080 8081 9000 3000"
