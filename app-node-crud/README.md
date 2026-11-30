# Laboratório CRUD de alunos — Node.js + SonarQube

Projeto de laboratório de Fundamentos de DevOps. CRUD simples com Express, interface web e armazenamento JSON local, sem banco externo.

## Requisitos
- Node.js 20+ e npm
- SonarScanner CLI e acesso ao SonarQube para análise (opcional para uso da aplicação)

## Executar
```bash
npm install
npm test
npm start
```
Abra `http://localhost:3000`.

## Endpoints
- `GET /api/health` — saúde
- `GET /api/alunos` — listar
- `POST /api/alunos` — cadastrar
- `PUT /api/alunos/:id` — atualizar
- `DELETE /api/alunos/:id` — excluir

Exemplo de corpo JSON: `{ "nome": "Ana Silva", "email": "ana@example.com", "curso": "Redes de Computadores" }`.

## Analisar com SonarQube
1. Crie um projeto manual no SonarQube com **Project key** `lab-crud-alunos` (ou ajuste a chave no arquivo `sonar-project.properties`).
2. Crie um token de análise nas instruções do SonarQube. Não coloque tokens dentro de arquivos versionados.
3. No diretório raiz do projeto, use:

```bash
export SONAR_TOKEN='COLE_AQUI_O_TOKEN_DO_LAB'
sonar-scanner -Dsonar.host.url=http://localhost:9000
unset SONAR_TOKEN
```

Se scanner e SonarQube estiverem em VMs diferentes, substitua `localhost` pelo IP do SonarQube acessível a partir da VM do scanner (ex.: `http://192.168.56.6:9000`).

## Alertas didáticos intencionais
- `src/quality-examples.js` contém código NÃO utilizado na aplicação, escrito **de propósito** para o SonarQube identificar potenciais problemas de manutenibilidade.
- Exemplos: variável não utilizada, comparação com `==`, duplicação de lógica e alto aninhamento de condicionais.
- O número e tipo exatos de alertas dependem da versão, Quality Profile e regras ativadas; não há garantia de um alerta específico.
- A interface também exibe notificações de sucesso/erro, validações e confirmação antes de excluir.

## Atenção
- Uso **somente didático/local**, não adequado à produção. Armazenamento JSON não lida com concorrência real e não existe autenticação/autorização.
- Não exponha essa aplicação na internet. O servidor escuta em todas as interfaces para funcionar no laboratório virtual; restrinja o acesso por rede/firewall.
