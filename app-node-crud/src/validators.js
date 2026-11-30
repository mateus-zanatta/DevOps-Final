'use strict';

function validateAluno(input) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    return 'Informe os dados do aluno.';
  }
  const nome = typeof input.nome === 'string' ? input.nome.trim() : '';
  const email = typeof input.email === 'string' ? input.email.trim().toLowerCase() : '';
  const curso = typeof input.curso === 'string' ? input.curso.trim() : '';
  if (nome.length < 3 || nome.length > 100) return 'Nome deve conter de 3 a 100 caracteres.';
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 150) return 'Informe um e-mail válido.';
  if (curso.length < 2 || curso.length > 100) return 'Informe o curso (2 a 100 caracteres).';
  return null;
}

function normalizeAluno(input) {
  return {
    nome: input.nome.trim(),
    email: input.email.trim().toLowerCase(),
    curso: input.curso.trim()
  };
}

module.exports = { validateAluno, normalizeAluno };
