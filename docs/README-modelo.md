# DevOps-Final

Laboratórios da unidade curricular **Fundamentos de DevOps** (UNISENAC Pelotas, Prof. Guto Muniz).

| Pasta | Laboratório | VMs |
| --- | --- | --- |
| `lab-vagrant/` | Vagrant: VM Rocky Linux 9 com Apache | web01 |
| `ansible-lab/` | Ansible: MariaDB e aplicação Java Easy Notes | control-node, app01, db01 |
| `sonarqube-lab/` | SonarQube + SonarScanner | sonarqube |
| `app-node-crud/` | Aplicação Node.js analisada pelo Sonar e publicada pelo Jenkins | – |
| `lab-jenkins/` | Jenkins: pipeline CI/CD com deploy no app01 | jenkins, app01 |
| `Jenkinsfile` | Pipeline: Checkout → Build → Test → Deploy → Health check | – |

Requisitos: Vagrant e Oracle VirtualBox (box `bento/rockylinux-9`, rede host-only 192.168.56.0/24).
Rode um laboratório por vez (`vagrant halt` no anterior).
