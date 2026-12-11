# ADR 0009 — Versão do Flutter fixada e Material pelo `material_ui`

**Status:** aceito · 2026-12-11

## Contexto

O CI instalava o Flutter `stable` do dia, e cada máquina usava a versão que tinha instalada. Isso funcionou até o Material e o Cupertino saírem do SDK: desde o Flutter 3.47, `package:flutter/material.dart` e os `Global*Localizations` são descontinuados em favor dos pacotes `material_ui` e `cupertino_ui`. O último CI verde rodou antes de o 3.50 virar o stable (novembro de 2026); com ele, o código gerava 19 avisos, e o próximo CI falharia sem que ninguém tivesse mudado nada no projeto.

A falta de versão fixa também fazia o `pubspec.lock` mudar conforme a máquina que rodava o `pub get`, porque o SDK prende versões de pacotes como `meta` e `test_api`. Além disso, os golden tests da F3 dependem da versão do Flutter que desenha a tela.

## Decisão

- A versão do Flutter é a do `.fvmrc` na raiz, hoje **3.50.1**, usada com o [fvm](https://fvm.app). O `pubspec.yaml` exige essa versão no mínimo (`flutter: ">=3.50.1"`, `sdk: ^3.14.0`).
- O CI instala a mesma versão (`flutter-version` em `ci.yml`) e tem um passo que falha se ela divergir do `.fvmrc`.
- Os hooks do Claude Code usam `fvm flutter` e `fvm dart` quando o repositório tem o `.fvmrc` e o fvm está instalado. Sem o fvm, eles voltam para o `flutter` do PATH, e o início da sessão avisa.
- O app importa o Material de `package:material_ui/material_ui.dart` e o Cupertino de `package:cupertino_ui`, os pacotes oficiais do time do Flutter.
- Subir de versão é uma mudança própria: o `.fvmrc`, o `ci.yml` e o `pubspec.lock` mudam juntos, num PR só.

## Consequências

- ✅ O CI não quebra sozinho quando sai um Flutter novo.
- ✅ O `pubspec.lock` sai igual em qualquer máquina, e os goldens são gerados pela mesma versão que os confere.
- ✅ Com o Dart 3.14, construtores podem usar parâmetro nomeado privado (`required this._campo`), e o lint já aplica isso.
- ⚠️ Toda máquina precisa do fvm (ou do Flutter 3.50.1 no PATH). No Windows, depois do merge: instalar o fvm e rodar `fvm install`.
- ⚠️ A versão do Flutter passa a ser atualizada à mão. Sem essa manutenção, o projeto envelhece.
- ⚠️ A biblioteca de componentes também mudou de versão. Mudança visível hoje: o fundo escurecido atrás dos diálogos passou de 54% para 32% de opacidade (`ColorScheme.scrim`, `material_ui` 1.12). Os botões continuam no estilo `material3`; a variante "Expressive" não é o padrão.
- ⚠️ A lista pronta `AppLocalizations.localizationsDelegates`, do código gerado pelo `gen-l10n`, ainda usa as traduções do SDK. Use a lista de `app.dart`.
- ⚠️ O servidor MCP do Dart (`dart mcp-server`) roda com o `dart` do PATH. Se esse SDK for mais antigo que o 3.50.1, a análise pelo MCP diverge da do projeto.
- Alternativa: fixar uma versão anterior ao 3.47 e adiar a troca para o `material_ui`. Descartada: a migração custou 17 imports e o ajuste dos delegates de localização, e adiá-la só a encareceria quando os goldens existissem.
- Alternativa: fixar só no CI, sem o fvm. Descartada: o lock continuaria mudando por máquina.
