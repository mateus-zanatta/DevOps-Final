'use strict';

const $ = id => document.getElementById(id);
let alunos = [];
let notificationTimer;

function notice(message, error = false) {
  const box = $('notice');
  box.textContent = message;
  box.className = `show${error ? ' error' : ''}`;
  clearTimeout(notificationTimer);
  notificationTimer = setTimeout(() => { box.className = ''; }, 4000);
}

async function api(path, options = {}) {
  const response = await fetch(path, options);
  if (response.status === 204) return null;
  const body = await response.json();
  if (!response.ok) throw new Error(body.erro || 'Erro de comunicação com a API.');
  return body;
}

function resetForm() {
  $('form').reset();
  $('id').value = '';
  $('form-title').textContent = 'Novo aluno';
  $('save').textContent = 'Cadastrar aluno';
  $('cancel').hidden = true;
}

function render() {
  const rows = $('rows');
  rows.replaceChildren();
  $('empty').hidden = alunos.length > 0;
  $('count').textContent = `${alunos.length} aluno(s)`;
  for (const aluno of alunos) {
    const tr = document.createElement('tr');
    for (const valor of [aluno.nome, aluno.email, aluno.curso]) {
      const td = document.createElement('td');
      td.textContent = valor; // textContent evita interpretar HTML informado pelo usuário.
      tr.append(td);
    }
    const actions = document.createElement('td');
    const edit = document.createElement('button');
    edit.textContent = 'Editar';
    edit.className = 'secondary';
    edit.addEventListener('click', () => editAluno(aluno.id));
    const remove = document.createElement('button');
    remove.textContent = 'Excluir';
    remove.className = 'danger';
    remove.addEventListener('click', () => deleteAluno(aluno.id));
    actions.append(edit, remove);
    tr.append(actions);
    rows.append(tr);
  }
}

async function loadAlunos() {
  alunos = await api('/api/alunos');
  render();
}

function editAluno(id) {
  const aluno = alunos.find(a => a.id === id);
  if (!aluno) return;
  $('id').value = aluno.id;
  $('nome').value = aluno.nome;
  $('email').value = aluno.email;
  $('curso').value = aluno.curso;
  $('form-title').textContent = 'Editar aluno';
  $('save').textContent = 'Salvar alterações';
  $('cancel').hidden = false;
  window.scrollTo({ top: 0, behavior: 'smooth' });
}

async function deleteAluno(id) {
  const aluno = alunos.find(a => a.id === id);
  if (!aluno || !confirm(`Excluir o cadastro de ${aluno.nome}?`)) return;
  try {
    await api(`/api/alunos/${encodeURIComponent(id)}`, { method: 'DELETE' });
    notice('Aluno excluído com sucesso.');
    if ($('id').value === id) resetForm();
    await loadAlunos();
  } catch (error) { notice(error.message, true); }
}

$('form').addEventListener('submit', async event => {
  event.preventDefault();
  const id = $('id').value;
  const payload = { nome: $('nome').value, email: $('email').value, curso: $('curso').value };
  try {
    await api(id ? `/api/alunos/${encodeURIComponent(id)}` : '/api/alunos', {
      method: id ? 'PUT' : 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload)
    });
    notice(id ? 'Aluno atualizado com sucesso.' : 'Aluno cadastrado com sucesso.');
    resetForm();
    await loadAlunos();
  } catch (error) { notice(error.message, true); }
});
$('cancel').addEventListener('click', resetForm);
loadAlunos().catch(error => notice(error.message, true));
