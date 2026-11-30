// Ponto de entrada usado pelo servico nodeapp do app01
// (ExecStart=/usr/bin/node /opt/nodeapp/server.js).
// Apenas carrega o servidor real da aplicacao.
require('./src/server');
