import React from 'react';
import Link from '@docusaurus/Link';
import Translate, {translate} from '@docusaurus/Translate';
import Layout from '@theme/Layout';
import CodeBlock from '@theme/CodeBlock';
import Mermaid from '@theme/Mermaid';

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

// Small line icons, drawn with the text color of the card.
const icons = {
  release: (
    <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="M21 12a9 9 0 1 1-3-6.7" />
      <path d="M21 4v5h-5" />
    </svg>
  ),
  widgets: (
    <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <rect x="3" y="3" width="7" height="7" rx="1.5" />
      <rect x="14" y="3" width="7" height="7" rx="1.5" />
      <rect x="3" y="14" width="7" height="7" rx="1.5" />
      <rect x="14" y="14" width="7" height="7" rx="1.5" />
    </svg>
  ),
  checked: (
    <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="M12 3l8 3v6c0 4.5-3.4 8.3-8 9-4.6-.7-8-4.5-8-9V6l8-3z" />
      <path d="M8.5 12l2.5 2.5 4.5-5" />
    </svg>
  ),
  monolith: (
    <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <rect x="4" y="3" width="16" height="18" rx="2" />
      <path d="M8 8h8M8 12h8M8 16h5" />
    </svg>
  ),
  monorepo: (
    <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <rect x="3" y="3" width="18" height="18" rx="2" />
      <rect x="6.5" y="7" width="4.5" height="10" rx="1" />
      <rect x="13" y="7" width="4.5" height="4.5" rx="1" />
      <rect x="13" y="13" width="4.5" height="4" rx="1" />
    </svg>
  ),
  multirepo: (
    <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <rect x="2.5" y="4" width="7" height="7" rx="1.5" />
      <rect x="14.5" y="4" width="7" height="7" rx="1.5" />
      <rect x="8.5" y="14" width="7" height="7" rx="1.5" />
      <path d="M6 11v1.5a2 2 0 0 0 2 2h.5M18 11v1.5a2 2 0 0 1-2 2h-.5" />
    </svg>
  ),
};

function Card({icon, title, to, children}) {
  const body = (
    <div className="feature-card">
      <span className="feature-card__icon">{icons[icon]}</span>
      <h3>{title}</h3>
      <p>{children}</p>
    </div>
  );
  return <div className="col col--4">{to ? <Link to={to} style={{color: 'inherit', textDecoration: 'none'}}>{body}</Link> : body}</div>;
}

function flow() {
  const t = (id, message) => translate({id, message});
  return `flowchart LR
  pkg["${t('home.flow.screens', 'Screens in Dart')}<br/>class HomeScreen extends Screen"]
  exp["trama export<br/>${t('home.flow.export', 'checks every screen')}"]
  files["${t('home.flow.files', 'JSON files')}<br/>${t('home.flow.where', 'assets, CDN or server')}"]
  app["${t('home.flow.app', 'Flutter app')}<br/>${t('home.flow.draws', 'draws it with your widgets')}"]
  pkg --> exp --> files --> app`;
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
          <span className="hero__badge">
            <Translate id="home.badge">Server-Driven UI · Flutter · Dart</Translate>
          </span>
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
              <Card icon="release" title={translate({id: 'home.f1.title', message: 'Change screens without a store release'})}>
                <Translate id="home.f1.text">
                  Export the screens again and upload the files. Installed apps load
                  the new version the next time they open the screen.
                </Translate>
              </Card>
              <Card icon="widgets" title={translate({id: 'home.f2.title', message: 'Your own widgets'})}>
                <Translate id="home.f2.text">
                  A screen names a component. The app registers the Flutter builder
                  that draws it, so screens use your design system.
                </Translate>
              </Card>
              <Card icon="checked" title={translate({id: 'home.f3.title', message: 'Checked on both sides'})}>
                <Translate id="home.f3.text">
                  The export checks every screen against the contracts. An older app
                  opens an older version or its bundled copy, never a screen it cannot draw.
                </Translate>
              </Card>
            </div>

            <div className="home-section">
              <h2>
                <Translate id="home.how.title">How it works</Translate>
              </h2>
              <p>
                <Translate id="home.how.text">
                  Screens are Dart classes. The export turns them into JSON files, and the
                  app draws each one with the widgets it registered.
                </Translate>
              </p>
              <Mermaid value={flow()} />
            </div>

            <div className="home-section">
              <h2>
                <Translate id="home.code.title">A screen is Dart</Translate>
              </h2>
              <p>
                <Translate id="home.code.text">
                  The names of Flutter, a state and an action: no JSON written by hand.
                </Translate>
              </p>
              <div className="row">
                <div className="col col--8 col--offset-2">
                  <CodeBlock language="dart" title="screens/lib/counter.dart">
                    {screen}
                  </CodeBlock>
                </div>
              </div>
            </div>

            <div className="home-section">
              <h2>
                <Translate id="home.add.title">Add it to your app</Translate>
              </h2>
              <p>
                <Translate id="home.add.text">
                  One app, one repository with several packages, or one repository per
                  team: trama fits each of them.
                </Translate>
              </p>
              <div className="row">
                <Card icon="monolith" to="/docs/add-to-your-app/monolith/" title={translate({id: 'home.add.monolith', message: 'Monolithic app'})}>
                  <Translate id="home.add.monolith.text">
                    Contracts, screens and app side in the package of the app.
                  </Translate>
                </Card>
                <Card icon="monorepo" to="/docs/add-to-your-app/monorepo/" title={translate({id: 'home.add.monorepo', message: 'Monorepo'})}>
                  <Translate id="home.add.monorepo.text">
                    A pub workspace: base_app, contracts, base_sdui and micro_sdui side by side.
                  </Translate>
                </Card>
                <Card icon="multirepo" to="/docs/add-to-your-app/multirepo/" title={translate({id: 'home.add.multirepo', message: 'Multirepo'})}>
                  <Translate id="home.add.multirepo.text">
                    Versioned contracts, one micro_sdui per team and a base_sdui that publishes them all.
                  </Translate>
                </Card>
              </div>
            </div>
          </div>
        </section>
      </main>
    </Layout>
  );
}
