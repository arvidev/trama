# Estabilidade

[English](STABILITY.md)

O que o trama mantém estável entre versões, o que conta como quebra e como
apps e telas de idades diferentes continuam funcionando juntos.

Os pacotes ainda não estão publicados. Até a 1.0.0 a API pode mudar em
qualquer versão; as regras abaixo valem a partir da 1.0.0.

## 1. O que tem versão

| O quê | Formato | Onde aparece |
|---|---|---|
| Pacotes (`trama_core`, `trama`, `trama_flutter`, `trama_components`, `trama_cli`, `trama_lint`) | SemVer, os seis sempre na mesma versão e lançados juntos | `pubspec.yaml` |
| Protocolo do documento | inteiro `sdui`: o protocolo do SDK que exportou a tela; só muda quando o formato quebra, e `sdui: 1` congela com a 1.0.0 | cada tela exportada |
| Gramática das expressões | inteiro `expr`: a menor gramática de que a tela precisa | `requires.expr` |
| Formato do manifesto | inteiro `manifest` | `manifest.json` |
| Componentes, ações, funções e serviços | inteiro `version` por spec | `requires` e `capabilities.json` |

Uma versão para todos os pacotes: `dart run
tool/version_sync/bin/version_sync.dart set <versão>` (na raiz do
repositório) leva todos eles, e as dependências de um no outro, para
`^<versão>`, e o CI reprova quando dois divergem.

As versões mínimas de Dart e Flutter só sobem numa versão minor, com aviso
no CHANGELOG.

## 2. O que é público

- As bibliotecas fora de `lib/src/`: `package:trama_core/trama.dart`,
  `widgets.dart`, `authoring.dart`, `export.dart`, `io.dart` e
  `testing.dart`; `package:trama/trama.dart`, `widgets.dart`, `export.dart`
  e `testing.dart`; `package:trama_flutter/trama_flutter.dart`;
  `package:trama_components/widgets.dart` e `material.dart`.
- Os comandos do executável `trama` (`trama_cli`): `export`, `check`,
  `capabilities` e `doctor`, suas opções e códigos de saída (`0` sucesso,
  `1` desatualizado com `--check`, `2` tela inválida, `3` uma versão do app
  perdeu uma tela com `--require-compatible`, `64` erro de uso), e o JSON
  de `trama check --format json`.
- O JSON do documento, do `manifest.json` e do `capabilities.json`, e os
  JSON Schemas que a exportação grava (`--schema`, `--manifest-schema`,
  `--capabilities-schema`).
- Os códigos dos problemas de validação e dos diagnósticos da exportação.
- Os códigos das regras do `trama_lint` (vão em comentários `// ignore:`) e
  seus presets `recommended.yaml` e `strict.yaml`.

Não é público: tudo em `lib/src/`, `package:trama_core/renderer.dart`,
membros marcados com `@experimental` ou `@internal`, o texto das mensagens,
o resumo de `--summary` e os pixels exatos que o `trama_components`
desenha.

## 3. O que é quebra

- Remover ou renomear um símbolo público.
- Mudar uma assinatura de um jeito que quebra quem já chama.
- Adicionar um membro sem implementação padrão a uma porta que o app
  implementa (`TramaService`, `TramaSource`, `TramaStorage`,
  `TramaNavigator`, `TramaObserver` e as outras interfaces).
- Adicionar um subtipo a uma classe `sealed`.
- A mesma fonte DSL gerar um documento que se comporta diferente.
- Mudar um padrão documentado.
- Remover uma opção ou um código de saída do comando de exportação.

Uma quebra exige uma nova versão major.

## 4. O que não é quebra

- Símbolo, parâmetro opcional, componente, ação, função ou versão de spec
  novos.
- Uma observação nova para os observadores.
- Bytes diferentes no JSON exportado com o mesmo comportamento.
- Uma mudança visual do `trama_components` que não muda nenhum token do
  tema.

## 5. Protocolo

- Dentro de um `sdui`, um documento que abria continua abrindo e se
  comporta igual.
- O SDK lê só o próprio `sdui`. Não há conversores de formatos antigos:
  quem atualiza o SDK exporta as telas de novo e mantém os arquivos antigos
  para apps antigos, ou pede a esses usuários que atualizem.
- Recursos novos chegam pelo `requires`, não por um `sdui` novo. Uma chave
  de `requires` que o app não conhece torna o candidato não abrível (falha
  fechada).
- Chaves que começam com `$` (no documento, nos nós e nos passos) são
  reservadas a metadados, e os leitores as ignoram. `{"$": "..."}` como
  valor é uma expressão.
- Uma chave nova no `manifest.json` é aditiva: os leitores ignoram chaves
  que não conhecem. Um formato de manifesto que quebre viria num arquivo à
  parte, ao lado do atual.

## 6. Estratégias de compatibilidade

O trama não promete prazo de vida para versões antigas do app. Ele entrega
estratégias, e cada empresa escolhe quais versões do app atende:

| Estratégia | Como funciona |
|---|---|
| Requisitos por tela | cada candidato exportado lista em `requires` o protocolo, a gramática e a versão de cada componente, ação, função e serviço que usa; o app abre só os candidatos que atende |
| Fallback por nó | `Fallback(child:, fallback:)`: o app sem o componente de `child` mostra `fallback` |
| Candidatos guardados | `--previous` guarda no manifesto candidatos antigos de cada tela (`--keep <n>`, 5 por padrão) |
| Armazenamento por versão | `--keep-for caps/a.json,caps/b.json` guarda, para cada versão do app listada, o candidato mais novo que ela abre, e nada além; apagar um arquivo libera os candidatos dele na exportação seguinte |
| Portão de compatibilidade | `--require-compatible` com `--capabilities` ou `--keep-for`: código de saída `3`, sem gravar nada, quando uma versão listada perderia uma tela que abria |
| Negociação no servidor | `CapabilitiesHeader` envia o hash das capacidades do app; o servidor responde com `Manifest.select` |
| Cópia empacotada | o app leva telas no binário, a última opção quando nada mais abre |
| Forçar atualização | quando nada abre, o carregamento falha com um `TramaLoadError` de tipo `ErrorKind.version` e a lista `missing`; o app mostra a tela de atualização |

A pasta `capabilities/` da empresa decide quais versões do app são
atendidas: cada app lançado grava o seu `capabilities.json` (`trama
capabilities` faz isso, ou um teste com `registry.capabilities.toJson()`),
e a exportação no CI guarda e protege essas versões:

```yaml
- name: Exportar as telas
  working-directory: screens
  run: >-
    dart run trama_cli:trama export
    --previous published/shop/manifest.json
    --keep-for ../capabilities/app-3.1.json,../capabilities/app-4.0.json
    --require-compatible
```

Detalhes e o lado do servidor estão no
[guia das estratégias de compatibilidade](https://trama.arvidev.com/pt-BR/docs/reference/compatibility/#compatibility-strategies)
(em inglês).

## 7. Obsoleto e migração

- Para remover um símbolo público, uma versão minor o marca com
  `@Deprecated` e traz uma regra de `dart fix`; a major seguinte o remove.
  `dart fix --apply` migra o código.
- As regras ficam em `packages/<pacote>/lib/fix_data/*.yaml`, e cada uma
  tem um caso em `packages/<pacote>/test_fixes/` (o código antigo no
  `.dart`, o corrigido no `.dart.expect`); o CI roda
  `dart fix --compare-to-golden` ali. As regras ficam depois que o símbolo
  sai, para corrigir também código que pula versões.
- Elas cobrem renomear classe, método, construtor ou parâmetro, adicionar,
  remover ou mudar parâmetro, e trocar um elemento por outro. A troca não
  muda o `import`, e renomear supõe a mesma biblioteca; por isso as
  renomeações da DSL ficam na mesma biblioteca.
- Cada major vem com um guia de migração em
  `packages/<pacote>/doc/migration/v<major>.md`.
- A partir da 1.0.0, o CI compara a API pública de cada pacote com a última
  versão no pub.dev (`dart_apitool`) e reprova uma quebra sem major nova.

## 8. Suporte

Só a versão mais nova recebe correções; majors antigas não têm manutenção.

Não há processo de RFC: os mantenedores decidem as mudanças em aberto, nas
issues e nos pull requests.
