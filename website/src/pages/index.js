import React from 'react';
import Link from '@docusaurus/Link';
import Translate, {translate} from '@docusaurus/Translate';
import Layout from '@theme/Layout';
import CodeBlock from '@theme/CodeBlock';

const screen = `import 'package:trama/widgets.dart';

final count = state('count', 0);

final screen = Screen(
  id: 'demo/counter',
  build: () => Column(children: [
    Text('$count taps'),
    FilledButton(
      onPressed: Do.set(count, count + 1),
      child: const Text('+'),
    ),
  ]),
);`;

function Feature({title, children}) {
  return (
    <div className="col col--4">
      <h3>{title}</h3>
      <p>{children}</p>
    </div>
  );
}

export default function Home() {
  return (
    <Layout
      title={translate({id: 'home.title', message: 'Server-Driven UI for Flutter'})}
      description={translate({
        id: 'home.description',
        message:
          'trama is a Server-Driven UI SDK for Flutter: screens written in Dart with the names of Flutter, exported to JSON and rendered by your app.',
      })}>
      <header className="hero hero--trama">
        <div className="container">
          <h1 className="hero__title">trama</h1>
          <p className="hero__subtitle">
            <Translate id="home.tagline">
              Server-Driven UI for Flutter. Write screens in Dart with the names of
              Flutter, export them to JSON and let your app render them with its own
              widgets.
            </Translate>
          </p>
          <div className="buttons">
            <Link className="button button--primary button--lg" to="/docs/getting-started/">
              <Translate id="home.start">Get started</Translate>
            </Link>
            <Link className="button button--secondary button--lg" to="/docs/intro/">
              <Translate id="home.intro">What is trama?</Translate>
            </Link>
          </div>
        </div>
      </header>
      <main>
        <section className="features--trama">
          <div className="container">
            <div className="row">
              <Feature title={translate({id: 'home.f1.title', message: 'Release without a release'})}>
                <Translate id="home.f1.text">
                  Change texts, layouts, flows and offers on the server. Every installed
                  app picks them up on the next load.
                </Translate>
              </Feature>
              <Feature title={translate({id: 'home.f2.title', message: 'Your design system'})}>
                <Translate id="home.f2.text">
                  Screens name components; the app decides which widgets they become.
                  Contracts keep both sides in step.
                </Translate>
              </Feature>
              <Feature title={translate({id: 'home.f3.title', message: 'Safe by contract'})}>
                <Translate id="home.f3.text">
                  The export checks every screen, and an older app opens an older
                  compatible version or its bundled copy, never a screen it cannot render.
                </Translate>
              </Feature>
            </div>
            <div className="row" style={{marginTop: '2rem'}}>
              <div className="col col--8 col--offset-2">
                <CodeBlock language="dart" title="screens/lib/screens/counter.dart">
                  {screen}
                </CodeBlock>
              </div>
            </div>
          </div>
        </section>
      </main>
    </Layout>
  );
}
