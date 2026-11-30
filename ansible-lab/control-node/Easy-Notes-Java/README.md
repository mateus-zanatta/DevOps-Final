# Easy Notes — Aplicação Java atualizada

API REST de anotações baseada no projeto original Easy Notes.

## Tecnologias
- Java 21
- Spring Boot 4.1.1
- Maven 3.9+ (instalado no sistema; não usar o Maven Wrapper antigo 3.5)
- Spring Data JPA / Hibernate
- MySQL 8.4 ou MariaDB compatível

## Configurar banco
Crie no servidor de banco a base `notes_app` e um usuário de aplicação com permissões sobre essa base.
Configure no ambiente em que a aplicação será executada:

```bash
export NOTES_DB_URL='jdbc:mysql://192.168.1.4:3306/notes_app'
export NOTES_DB_USER='notesapp'
export NOTES_DB_PASSWORD='DEFINA_UMA_SENHA_FORTE'
```

O endereço 192.168.1.4 é o servidor `db01` previsto para o laboratório.

## Compilar e iniciar
```bash
mvn clean package
java -jar target/easy-notes-1.0.0.jar
```

Para executar sem gerar JAR: `mvn spring-boot:run`.

## Testar endpoints
- `GET /api/notes`
- `POST /api/notes` com JSON `{"title":"Aula","content":"Exemplo"}`
- `GET /api/notes/{id}`
- `PUT /api/notes/{id}`
- `DELETE /api/notes/{id}`

Exemplo:
```bash
curl -X POST http://localhost:8080/api/notes -H 'Content-Type: application/json' -d '{"title":"Aula","content":"Teste da API"}'
curl http://localhost:8080/api/notes
```

## Estado de validação
Os arquivos-fonte foram preparados para Java 21 e Spring Boot 4.1.1, mas a compilação e a execução com banco real ainda não foram verificadas neste ambiente.

Este ZIP contém somente a aplicação Java. As VMs e playbooks Ansible serão tratados separadamente.
