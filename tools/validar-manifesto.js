// Valida manifestos de lojas (config/*.json) usado pelo pipeline.
// JavaScript puro para Node.js, sem dependencias externas.
const fs = require('fs');
const path = require('path');

const alvo = process.argv[2];

if (!alvo) {
  console.error('Uso: node tools/validar-manifesto.js <caminho-do-arquivo.json>');
  process.exit(1);
}

const caminhoCompleto = path.resolve(alvo);
if (!fs.existsSync(caminhoCompleto)) {
  console.error(`Erro: arquivo não encontrado em ${caminhoCompleto}`);
  process.exit(1);
}

const conteudo = JSON.parse(fs.readFileSync(caminhoCompleto, 'utf8'));

if (!Array.isArray(conteudo.lojas) || conteudo.lojas.length === 0) {
  console.error('Erro: o campo "lojas" deve ser um array não vazio.');
  process.exit(1);
}

for (const loja of conteudo.lojas) {
  if (!loja.codigo || !loja.label) {
    console.error('Erro: cada item em "lojas" precisa conter "codigo" e "label".');
    process.exit(1);
  }
}

console.log(`Manifesto válido (${conteudo.lojas.length} loja(s) em ${alvo}).`);
