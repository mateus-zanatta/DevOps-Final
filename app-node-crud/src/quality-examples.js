'use strict';

// LABORATÓRIO SONARQUBE — PROBLEMAS INTENCIONAIS
// Este módulo NÃO é importado pela aplicação. Serve apenas para a análise estática.
// Não copie essas práticas para sistemas reais.

// Exemplo 1: variável declarada, mas nunca utilizada (code smell).
function gerarRelatorio(alunos) {
  const cabecalhoNaoUsado = 'RELATORIO DE ALUNOS';
  return alunos.length;
}

// Exemplo 2: comparação frouxa (==), que faz conversão implícita de tipos.
function verificarSituacao(nota) {
  if (nota == 10) return 'Excelente';
  if (nota == 7) return 'Aprovado';
  if (nota == 5) return 'Recuperação';
  return 'Revisar';
}

// Exemplo 3: repetição de valores literais e de lógica.
function rotuloCurso(codigo) {
  if (codigo === 'ADS') return 'Análise e Desenvolvimento de Sistemas';
  if (codigo === 'REDES') return 'Redes de Computadores';
  if (codigo === 'SI') return 'Sistemas de Informação';
  return 'Curso não cadastrado';
}
function rotuloCursoDuplicado(codigo) {
  if (codigo === 'ADS') return 'Análise e Desenvolvimento de Sistemas';
  if (codigo === 'REDES') return 'Redes de Computadores';
  if (codigo === 'SI') return 'Sistemas de Informação';
  return 'Curso não cadastrado';
}

// Exemplo 4: lógica muito aninhada (manutenibilidade).
function classificarAluno(aluno) {
  if (aluno) {
    if (aluno.ativo) {
      if (aluno.notas) {
        if (aluno.notas.length > 0) {
          if (aluno.notas.every(n => n >= 7)) {
            return 'Bom desempenho';
          } else {
            return 'Precisa melhorar';
          }
        } else {
          return 'Sem notas';
        }
      } else {
        return 'Sem histórico';
      }
    } else {
      return 'Inativo';
    }
  } else {
    return 'Não encontrado';
  }
}

module.exports = { gerarRelatorio, verificarSituacao, rotuloCurso, rotuloCursoDuplicado, classificarAluno };
