# Desliga todas as VMs do Vagrant que estiverem ligadas neste computador.
# Uso (PowerShell, na pasta do projeto):  .\scripts\desligar-tudo.ps1
# Se o Windows bloquear o script, rode antes:
#   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
$linhas = vagrant global-status --prune
foreach ($linha in $linhas) {
    if ($linha -match '^\s*([0-9a-f]{7})\s+\S+\s+\S+\s+running') {
        $id = $Matches[1]
        Write-Host "Desligando VM $id ..."
        vagrant halt $id
    }
}
vagrant global-status
