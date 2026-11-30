'use strict';

const express = require('express');
const path = require('node:path');
const { randomUUID } = require('node:crypto');
const { readAll, saveAll } = require('./store');
const { validateAluno, normalizeAluno } = require('./validators');

const app = express();
app.disable('x-powered-by');
app.use(express.json({ limit: '32kb' }));
app.use(express.static(path.join(__dirname, '..', 'public')));

app.get('/api/health', (req, res) => res.json({ status: 'ok' }));

app.get('/api/alunos', (req, res) => {
  res.json(readAll());
});

app.post('/api/alunos', (req, res) => {
  const erro = validateAluno(req.body);
  if (erro) return res.status(400).json({ erro });
  const alunos = readAll();
  const novo = { id: randomUUID(), ...normalizeAluno(req.body) };
  if (alunos.some(a => a.email === novo.email)) {
    return res.status(409).json({ erro: 'Já existe um aluno com este e-mail.' });
  }
  alunos.push(novo);
  saveAll(alunos);
  return res.status(201).json(novo);
});

app.put('/api/alunos/:id', (req, res) => {
  const erro = validateAluno(req.body);
  if (erro) return res.status(400).json({ erro });
  const alunos = readAll();
  const index = alunos.findIndex(a => a.id === req.params.id);
  if (index === -1) return res.status(404).json({ erro: 'Aluno não encontrado.' });
  const dados = normalizeAluno(req.body);
  if (alunos.some(a => a.email === dados.email && a.id !== req.params.id)) {
    return res.status(409).json({ erro: 'Já existe um aluno com este e-mail.' });
  }
  alunos[index] = { id: req.params.id, ...dados };
  saveAll(alunos);
  return res.json(alunos[index]);
});

app.delete('/api/alunos/:id', (req, res) => {
  const alunos = readAll();
  const index = alunos.findIndex(a => a.id === req.params.id);
  if (index === -1) return res.status(404).json({ erro: 'Aluno não encontrado.' });
  alunos.splice(index, 1);
  saveAll(alunos);
  return res.status(204).end();
});

app.use((err, req, res, next) => {
  if (err instanceof SyntaxError && 'body' in err) {
    return res.status(400).json({ erro: 'JSON inválido.' });
  }
  console.error('Erro interno:', err);
  return res.status(500).json({ erro: 'Erro interno.' });
});

module.exports = app;
