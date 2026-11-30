'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { validateAluno, normalizeAluno } = require('../src/validators');

test('aceita aluno válido', () => {
  assert.equal(validateAluno({ nome: 'Ana Silva', email: 'ana@example.com', curso: 'Redes' }), null);
});

test('rejeita nome curto', () => {
  assert.match(validateAluno({ nome: 'A', email: 'ana@example.com', curso: 'Redes' }), /Nome/);
});

test('rejeita email inválido', () => {
  assert.match(validateAluno({ nome: 'Ana Silva', email: 'email-invalido', curso: 'Redes' }), /e-mail/);
});

test('normaliza espaços e email', () => {
  assert.deepEqual(normalizeAluno({ nome: ' Ana ', email: ' ANA@EXAMPLE.COM ', curso: ' Redes ' }), {
    nome: 'Ana', email: 'ana@example.com', curso: 'Redes'
  });
});
