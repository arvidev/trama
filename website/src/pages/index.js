import React from 'react';
import Link from '@docusaurus/Link';
import Translate, {translate} from '@docusaurus/Translate';
import Layout from '@theme/Layout';
import CodeBlock from '@theme/CodeBlock';

const screen = `import 'package:trama/widgets.dart';

final class CounterScreen extends Screen {
  CounterScreen() : super('demo/counter');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      Text('$count taps'),
      FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const Text('+'),
      ),
    ],
  );
}`;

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
              <Feature title={translate({id: 'home.f1.title', message: 'Change screens without a store release'})}>
                <Translate id="home.f1.text">
                  Export the screens again and upload the files. Installed apps load
                  the new version the next time they open the screen.
                </Translate>
              </Feature>
              <Feature title={translate({id: 'home.f2.title', message: 'Your own widgets'})}>
                <Translate id="home.f2.text">
                  A screen names a component. The app registers the Flutter builder
                  that draws it, so screens use your design system.
                </Translate>
              </Feature>
              <Feature title={translate({id: 'home.f3.title', message: 'Checked on both sides'})}>
                <Translate id="home.f3.text">
                  The export checks every screen against the contracts. An older app
                  opens an older version or its bundled copy, never a screen it cannot draw.
                </Translate>
              </Feature>
            </div>
            <div className="row" style={{marginTop: '2rem'}}>
              <div className="col col--8 col--offset-2">
                <CodeBlock language="dart" title="screens/lib/counter.dart">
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
