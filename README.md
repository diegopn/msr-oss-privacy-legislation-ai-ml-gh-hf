<h1 align="center">Leis de privacidade em projetos Open Source de IA/ML</h1>

<p align="center">Pipeline de pesquisa em R para encontrar e analisar menções a leis de privacidade em issues do GitHub e Discussions do Hugging Face.</p>

<p align="center">
  <a href="https://diegopn.github.io/msr-oss-privacy-legislation-ai-ml-gh-hf/">Abrir resultados</a> ·
  <a href="config/">Consultar o protocolo</a> ·
  <a href="#como-executar">Executar o pipeline</a>
</p>

<p align="center">
  <a href="https://www.r-project.org/"><img alt="R 4.6.0 ou superior" src="https://img.shields.io/badge/R-4.6.0%2B-276DC3?style=for-the-badge&logo=r&logoColor=white"></a>
  <a href="https://quarto.org/"><img alt="Quarto" src="https://img.shields.io/badge/Quarto-39729E?style=for-the-badge&logo=quarto&logoColor=white"></a>
  <a href="https://docs.github.com/en/rest"><img alt="GitHub REST API" src="https://img.shields.io/badge/GitHub_API-181717?style=for-the-badge&logo=github&logoColor=white"></a>
  <a href="https://huggingface.co/docs/hub"><img alt="Hugging Face Hub API" src="https://img.shields.io/badge/Hugging_Face_API-FFD21E?style=for-the-badge&logo=huggingface&logoColor=111111"></a>
  <a href="https://parquet.apache.org/"><img alt="Apache Parquet" src="https://img.shields.io/badge/Apache_Parquet-50ABF1?style=for-the-badge&logo=apacheparquet&logoColor=white"></a>
  <a href="LICENSE"><img alt="Licença MIT" src="https://img.shields.io/badge/License-MIT-2ea44f?style=for-the-badge&logo=opensourceinitiative&logoColor=white"></a>
</p>

Este projeto investiga como desenvolvedores discutem leis e preocupações de privacidade em projetos públicos de IA/ML. O pipeline pesquisa e coleta conteúdo de issues do GitHub e de Discussions do Hugging Face, seleciona uma amostra e prepara os dados para análise e publicação em um site Quarto.

> **Como interpretar os dados:** uma menção a uma lei é evidência de uma discussão textual. Ela não demonstra, por si só, conformidade ou violação legal. Os critérios de descoberta e a cobertura da coleta ainda precisam de validação empírica.

## O que o projeto oferece

- Busca menções a GDPR, CCPA, CPRA e Data Protection Act em issues do GitHub e Discussions do Hugging Face.
- Seleciona uma amostra de projetos públicos e registra evidências com contexto e origem.
- Organiza os achados por direitos, princípios, preocupações e etapas do desenvolvimento.
- Prepara dados e análises para uma pesquisa reprodutível.
- Gera resultados e conteúdo para o site Quarto.

## Visão geral

| Etapa | O que acontece | Resultado |
|---|---|---|
| Descoberta | Localiza conversas públicas com termos de leis de privacidade e aplica critérios de escopo para IA/ML. | Candidatos elegíveis por plataforma. |
| Coleta | Recupera o texto inicial, comentários ou mensagens, datas e metadados necessários para auditoria. | Tabelas Parquet e respostas brutas por execução. |
| Amostragem | Estratifica unidades com evidência legal por plataforma, tipo de repositório e lei. | População, amostra e manifesto reproduzível. |
| Análise | Organiza evidências para responder às questões de pesquisa. | Tabelas, figuras, relatórios e site Quarto. |

## Perguntas de pesquisa

| Questão | O que será observado |
|---|---|
| **RQ1** | Quais direitos e princípios de privacidade aparecem? O texto inicial é separado dos comentários. |
| **RQ2** | Quais preocupações aparecem e como se relacionam às 24 categorias do estudo-base? |
| **RQ3** | A quais das nove etapas do desenvolvimento de IA/ML/LLM as preocupações se referem? |

GitHub e Hugging Face contribuem para as três questões. A comparação com projetos Open Source em geral é usada em RQ1 e RQ2.

## Estrutura do repositório

A organização acompanha o caminho dos dados: configuração do protocolo, coleta, tratamento e análise ficam em `src/`; os dados e resultados ficam em `inputs/` e `outputs/`; os arquivos de apresentação ficam em `site/`.

| Caminho | Função |
|---|---|
| `main.R` | Entrada de linha de comando e execução do pipeline. |
| `config/` | Protocolo, termos, leis, critérios, limites e parâmetros. |
| `src/` | Aplicação, clientes das APIs, coleta, seleção, análise, armazenamento e relatórios. |
| `inputs/` | Coletas Parquet, amostras, respostas brutas e arquivos de coleta. |
| `outputs/` | Tabelas, figuras, relatórios e metadados derivados. |
| `site/`, `_site/` | Fontes da página e site renderizado pelo Quarto. |
| `tests/` | Contratos e testes com respostas simuladas das APIs. |

## Instalação

### Pré-requisitos

| Ferramenta | Requisito | Para que serve |
|---|---|---|
| R | 4.6.0 ou superior | Executar coleta e análise. |
| Quarto | Versão atual | Pré-visualizar ou renderizar o site. |
| Git | Instalado no sistema | Baixar o repositório. |

### Baixar o projeto

Execute no terminal:

```bash
git clone https://github.com/diegopn/msr-oss-privacy-legislation-ai-ml-gh-hf.git
cd msr-oss-privacy-legislation-ai-ml-gh-hf
```

### Instalar as dependências do R

No console do R, instale `pak` e as versões usadas pelo projeto:

```r
install.packages("pak", repos = "https://cloud.r-project.org")
pak::pkg_install(c(
  "R6@2.6.1", "yaml@2.3.12", "jsonlite@2.0.0", "httr2@1.3.0",
  "arrow@26.0.1", "dplyr@1.1.4", "digest@0.6.39",
  "testthat@3.3.2", "cyclocomp@1.1.1"
))
```

### Configurar os tokens

As coletas usam `GITHUB_TOKEN` e `HF_TOKEN`. Crie o arquivo local a partir do modelo:

```bash
cp .env.example .env
```

No Windows PowerShell, use `Copy-Item .env.example .env`. Edite `.env` e preencha os valores. O arquivo é ignorado pelo Git; não publique tokens em issues, logs ou commits. Os tokens não são gravados nas respostas, manifestos ou no site. Sem token, as APIs aplicam as cotas anônimas.

## Como executar

Rode os comandos a partir da raiz do repositório. Consulte primeiro a ajuda:

```bash
Rscript main.R --help
```

Sem argumentos, `main.R` também exibe a ajuda. A tabela mostra o efeito de cada modo:

| Comando | O que faz |
|---|---|
| `Rscript main.R --pilot` | Faz uma coleta limitada em bancos de piloto separados; não gera o site nem altera os bancos oficiais ou as planilhas de análise. Substitui os artefatos do piloto anterior. |
| `Rscript main.R --github` | Inicia uma nova coleta oficial do GitHub e atualiza o banco dessa plataforma. |
| `Rscript main.R --huggingface` | Inicia uma geração Hugging Face nova e coleta `model`, `dataset`, `space` e `kernel` em sequência. Se a execução falhar, repetir o comando retoma a tentativa salva e ignora os tipos já concluídos. Só ativa a geração quando os quatro bancos passam pela validação. |
| `Rscript main.R --huggingface-model` | Coleta `model`, mantendo os outros tipos completos. Repetir após uma falha retoma o staging preservado. |
| `Rscript main.R --huggingface-dataset` | Coleta `dataset`, mantendo os outros tipos completos. Repetir após uma falha retoma o staging preservado. |
| `Rscript main.R --huggingface-space` | Coleta `space`, mantendo os outros tipos completos. Repetir após uma falha retoma o staging preservado. |
| `Rscript main.R --huggingface-kernel` | Coleta `kernel`, mantendo os outros tipos completos. Repetir após uma falha retoma o staging preservado. |
| `Rscript main.R --analyze` | Analisa somente com uma coleta GitHub completa e os quatro tipos HF completos, compatíveis e com corpos brutos íntegros. Depois, renderiza o site. Não inicia uma coleta. |
| `Rscript main.R --run` | Inicia novas coletas oficiais do GitHub e do Hugging Face em sequência; analisa e gera o site depois da validação. |
| `Rscript main.R --internal tests` | Executa os contratos e testes com APIs simuladas, sem chamadas às APIs externas. |

### Testar o fluxo com um piloto

Antes de iniciar uma coleta integral, execute:

```bash
Rscript main.R --pilot
```

O piloto é uma prévia técnica, não uma estimativa da cobertura, do tempo ou do consumo de cota da coleta integral.

### Coletas completas e comandos por tipo

`--huggingface` sempre cria uma geração nova: executa `model`, `dataset`, `space` e `kernel` em sequência e não incorpora resultados de comandos específicos anteriores. Se qualquer etapa falhar, a geração ativa anterior continua preservada e a tentativa incompleta fica visível em `inputs/data/staging/`.

Para avançar ou retomar um tipo isolado, execute o comando correspondente:

```bash
Rscript main.R --huggingface-model
Rscript main.R --huggingface-dataset
Rscript main.R --huggingface-space
Rscript main.R --huggingface-kernel
```

Cada comando acessa apenas o banco do tipo informado e começa esse tipo novamente. Uma tentativa incompleta anterior daquele tipo é removida quando uma nova tentativa começa. Os bancos dos tipos irmãos completos são preservados. O catálogo só ativa a análise da nova coleta quando todos os quatro tipos e as licenças exigidas estiverem concluídos.

O catálogo mantém no máximo duas coletas oficiais completas de cada plataforma: a mais recente e uma anterior. Uma tentativa incompleta nunca substitui a última coleta completa; a análise continua usando essa coleta completa preservada. Para analisar uma nova coleta, GitHub e os quatro tipos Hugging Face precisam estar completos e compatíveis. Tipos ausentes, parciais, incompatíveis ou com respostas brutas alteradas bloqueiam a exportação.

`--github` e `--huggingface` podem rodar em terminais separados. Os quatro comandos específicos do Hugging Face compartilham o mesmo bloqueio e devem ser executados um por vez.

### Visualizar ou renderizar o site

Depois de preparar os dados, execute na raiz:

```bash
quarto preview
quarto render
```

`quarto preview` abre uma prévia local; `quarto render` gera os arquivos estáticos em `_site/`. A renderização local não cria commits nem publica o site.

## Protocolo de coleta

O protocolo configurado no código é a versão **1.4.0**. As consultas de coleta usam os sete termos legais reportados no artigo; a verificação posterior do texto também inclui a variante `data-protection-act`, usada no script de replicação. As duas listas estão em [`config/settings.yml`](config/settings.yml). Licenças, conceitos, taxonomia, limites e etapas também estão definidos em [`config/`](config/). O corte inclusivo próprio desta pesquisa é **22/09/2026 UTC** e se aplica à data do conteúdo, não à data de criação do repositório.

### Critérios por plataforma

| Critério | GitHub | Hugging Face |
|---|---|---|
| Escopo comum | Repositório público, licença SPDX aprovada pela lista OSI local e evidência de finalidade em IA/ML. Cada identificador de uma expressão de licença precisa ser aprovado. | Os mesmos critérios comuns; os tipos de repositório considerados são modelos, datasets, Spaces e Kernels. |
| Unidade procurada | Issues públicas fechadas que contenham termos legais; o repositório precisa ter sinal de IA/ML e evidência técnica. A issue não precisa mencionar IA. | Discussions fechadas em repositórios elegíveis. |
| Exclusões e tratamento | Pull requests e autores identificados como bots são excluídos; comentários de bots podem fornecer evidência. A coleta lê manifestos na raiz e o README quando necessário, sem percorrer código ou subdiretórios. | Pull requests e autores-bot são excluídos; comentários de bots são preservados. Buckets não entram porque não têm Discussions. O status gated é registrado quando disponível, mas não exclui o repositório. |
| Falhas e datas | Datas ausentes ou inválidas não comprovam elegibilidade. | Repositórios sem endpoint acessível de Discussions são excluídos da população elegível; falhas técnicas ficam registradas como lacunas. |

Menções legais são confirmadas no conteúdo coletado. O processo não conclui conformidade jurídica. Não há corte por popularidade; um tópico de IA/ML é sinal de descoberta, não prova automática do escopo técnico.

## Piloto, paginação e limites

Os valores abaixo limitam apenas o piloto; não são tetos da coleta oficial.

| Limite do piloto | GitHub | Hugging Face |
|---|---:|---:|
| Resultados de busca por termo / repositórios descobertos por tipo | 1.000 | 1.000 por tipo |
| Issues / Discussions processadas | Até 100 issues | Até 20 Discussions por repositório |
| Repositórios elegíveis processados | — | Até 1.000 por tipo |
| Comentários processados | Até 20 por issue | — |

As APIs ainda impõem limites por chamada, como 100 itens por página e 1.000 resultados por busca do GitHub. Na coleta oficial, as buscas são subdivididas quando alcançam esse limite e paginadas para recuperar a população. No fim da coleta do GitHub, o programa faz duas passagens de nova tentativa para itens pendentes, dentro dos orçamentos configurados.

Pendências que não puderem ser resolvidas ficam registradas como pendentes ou inconclusivas e fora da população analítica. Elas não invalidam automaticamente toda a coleta concluída. O resumo aparece no terminal e no banco.

Antes da primeira coleta oficial completa das duas plataformas, o site usa o piloto como prévia preliminar. A transição para dados oficiais é registrada; depois dela, a geração do site falha se os dados oficiais necessários estiverem ausentes, sem voltar ao piloto.

## Amostra e arquivos de saída

A amostra é composta por unidades com evidência legal e estratificada por plataforma, tipo de repositório e lei. O tamanho segue Cochran com correção para população finita, usando 99% de confiança, margem de 5%, proporção de 50%, amostragem sem reposição e a semente `20260920` acrescida do índice do estrato.

| Caminho | Conteúdo e uso |
|---|---|
| `inputs/data/pilot/<licença>/` | Coleta Parquet mais recente do piloto. |
| `inputs/data/github/<licença>/` | Coleta GitHub ativa, separada por licença. |
| `inputs/data/huggingface/models/<licença>/` | Modelos HF ativos, separados por licença. |
| `inputs/data/huggingface/datasets/<licença>/` | Datasets HF ativos, separados por licença. |
| `inputs/data/huggingface/spaces/<licença>/` e `kernels/<licença>/` | Spaces e Kernels HF ativos, separados por licença. |
| `inputs/archive/pilot/` | Estrutura reservada; o piloto mantém somente a coleta mais recente. |
| `inputs/archive/github/<id>/` e `inputs/archive/huggingface/<id>/` | Uma coleta completa anterior por hub, mantida localmente e fora do GitHub. |
| `inputs/data/staging/<plataforma>/<id>/` | Tentativa em andamento ou incompleta; fica visível para acompanhamento e não é usada na análise. |
| `inputs/catalog.json` | Estado de conclusão, geração ativa e histórico retido por plataforma. |
| `inputs/final/pilot/` | Resumo derivado da coleta piloto. |
| `inputs/final/github/` | Diário da coleta GitHub. |
| `inputs/final/huggingface/` | Diário e manifesto dos tipos HF ativos. |
| `inputs/data/huggingface/parquet-snapshot.json` | Referências Arrow às quatro pastas de tipo consumidas pela análise. |
| `inputs/raw/<plataforma>/` | Respostas recebidas das APIs, separadas por piloto, GitHub e Hugging Face. |
| `inputs/final/collection/` | População, amostra, planilhas e manifesto combinados para análise. |
| `inputs/final/archive/` | Versões anteriores dos arquivos de análise, mantidas localmente e fora do GitHub. |
| `outputs/` | Tabelas, figuras, relatórios e metadados derivados. |
| `site/` e `_site/` | Fontes do site e saída renderizada pelo Quarto. |

Os arquivos Parquet usam compressão Zstandard nível 19, dictionary encoding, sem estatísticas e partições por licença dentro de cada hub e tipo HF. O limite físico é estrito: cada arquivo tem menos de 98 MiB; o alvo configurado é 95 MiB. A coleta, a leitura e a análise usam exclusivamente Parquet; arquivos antigos em outros formatos ficam fora do fluxo do aplicativo.

## Site e publicação

A [página de resultados](https://diegopn.github.io/msr-oss-privacy-legislation-ai-ml-gh-hf/) apresenta os dados e relatórios gerados. Para abrir uma prévia ou gerar o site localmente, use os comandos da seção [Como executar](#como-executar).

O workflow [check.yml](.github/workflows/check.yml) executa os testes offline em pull requests e em atualizações de `main`. Após os testes passarem em `main`, [quarto-publish.yml](.github/workflows/quarto-publish.yml) renderiza e publica a página no GitHub Pages. A geração local não cria commits nem publica o site.

## Referências

As referências seguem a ABNT NBR 6023:2025. Os títulos estão vinculados às publicações de origem; o DOI facilita a identificação permanente dos artigos.

### Referências bibliográficas

- AMERSHI, S. et al. [Software engineering for machine learning: a case study](https://doi.org/10.1109/ICSE-SEIP.2019.00042). In: IEEE/ACM INTERNATIONAL CONFERENCE ON SOFTWARE ENGINEERING: SOFTWARE ENGINEERING IN PRACTICE, 41., 2019, Montreal. *Proceedings [...]*. Montreal: IEEE; ACM, 2019. p. 291–300. DOI: 10.1109/ICSE-SEIP.2019.00042.
- COHEN, J. [A coefficient of agreement for nominal scales](https://doi.org/10.1177/001316446002000104). *Educational and Psychological Measurement*, v. 20, n. 1, p. 37–46, 1960. DOI: 10.1177/001316446002000104.
- COCHRAN, W. G. [*Sampling techniques*](https://www.wiley.com/en-nl/sampling-techniques-3rd-edition-p-9780471162407). 3. ed. New York: John Wiley & Sons, 1977.
- GEBRU, T. et al. [Datasheets for datasets](https://doi.org/10.1145/3458723). *Communications of the ACM*, v. 64, n. 12, p. 86–92, 2021. DOI: 10.1145/3458723.
- HERWANTO, G. B. et al. [Toward a holistic privacy requirements engineering process: insights from a systematic literature review](https://doi.org/10.1109/ACCESS.2024.3380888). *IEEE Access*, v. 12, p. 47518–47542, 2024. DOI: 10.1109/ACCESS.2024.3380888.
- KAPITSAKI, G. M. [Regulatory compliance-readiness in the AI supply chain: examining datasets in Hugging Face](https://arxiv.org/abs/2607.03310). 2026. Preprint. arXiv:2607.03310. Acesso em: 10 nov. 2026.
- KAPITSAKI, G. M. et al. [Analyzing developer discussions on EU and US privacy legislation compliance in GitHub repositories](https://doi.org/10.1016/j.infsof.2026.108252). *Information and Software Technology*, v. 199, art. 108252, 2026. DOI: 10.1016/j.infsof.2026.108252.
- KOSENKOV, O. et al. [Privacy by design: aligning GDPR and software engineering specifications with a requirements engineering approach](https://doi.org/10.1016/j.infsof.2025.107946). *Information and Software Technology*, v. 190, art. 107946, 2026. DOI: 10.1016/j.infsof.2025.107946.
- MITCHELL, M. et al. [Model cards for model reporting](https://doi.org/10.1145/3287560.3287596). In: CONFERENCE ON FAIRNESS, ACCOUNTABILITY, AND TRANSPARENCY, 2019, Atlanta. *Proceedings [...]*. New York: ACM, 2019. p. 220–229. DOI: 10.1145/3287560.3287596.

### Relação das fontes com o projeto

| Fonte | Contribuição para este projeto |
|---|---|
| Amershi et al. (2019) | Contextualiza práticas e etapas de engenharia de software para ML, relacionadas ao foco de RQ3. |
| Cohen (1960) | Referência sobre concordância em categorias nominais. |
| Cochran (1977) | Fundamenta o cálculo do tamanho da amostra com correção para população finita. |
| Gebru et al. (2021) e Mitchell et al. (2019) | Referências sobre documentação de datasets e modelos no contexto de IA/ML. |
| Herwanto et al. (2024) e Kosenkov et al. (2026) | Situam privacidade e requisitos de software no campo de engenharia de software. |
| Kapitsaki (2026), preprint | Estudo relacionado à documentação e à conformidade em repositórios do Hugging Face. |
| Kapitsaki et al. (2026) | Trabalho relacionado à análise de discussões sobre legislação de privacidade no GitHub; inclui um [pacote de replicação](https://github.com/gkapi/github-privacy-law-issues-analysis). |

## Apoio

Se este projeto contribuir para sua pesquisa ou para o uso da ferramenta, você pode apoiar sua manutenção pelo [GitHub Sponsors](https://github.com/sponsors/diegopn).

<p align="left">
  <a href="https://github.com/sponsors/diegopn"><img alt="Apoie o projeto" src="https://img.shields.io/badge/Sponsor-EA4AAA?style=for-the-badge&logo=githubsponsors&logoColor=white"></a>
</p>

## Segurança

Consulte a [política de segurança](SECURITY.md) para ver o escopo e como relatar uma vulnerabilidade de forma privada.

## Licença

Distribuído sob a [Licença MIT](LICENSE).
