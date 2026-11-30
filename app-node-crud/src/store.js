'use strict';

const fs = require('node:fs');
const path = require('node:path');

const dataFile = process.env.DATA_FILE || path.join(__dirname, '..', 'data', 'alunos.json');

function readAll() {
  if (!fs.existsSync(dataFile)) return [];
  const contents = fs.readFileSync(dataFile, 'utf8');
  return JSON.parse(contents);
}

function saveAll(alunos) {
  fs.mkdirSync(path.dirname(dataFile), { recursive: true });
  const temporary = `${dataFile}.tmp`;
  fs.writeFileSync(temporary, JSON.stringify(alunos, null, 2));
  fs.renameSync(temporary, dataFile);
}

module.exports = { readAll, saveAll };
