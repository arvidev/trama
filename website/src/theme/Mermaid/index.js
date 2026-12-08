// The Mermaid component of @docusaurus/theme-mermaid, drawing one diagram
// at a time. Mermaid is a single mutable object: on a page with several
// diagrams, renders that overlap came back as empty SVGs. Each diagram
// here waits until the one before it has rendered (or failed, or a few
// seconds have passed) before it starts.
import React, {useEffect, useRef, useState} from 'react';
import ErrorBoundary from '@docusaurus/ErrorBoundary';
import {ErrorBoundaryErrorMessageFallback} from '@docusaurus/theme-common';
import {
  MermaidContainerClassName,
  useMermaidRenderResult,
} from '@docusaurus/theme-mermaid/client';

let queue = Promise.resolve();

// Resolves when this diagram may render; `done` lets the next one start.
function useTurn() {
  const [ready, setReady] = useState(false);
  const done = useRef(() => {});
  useEffect(() => {
    let release;
    const finished = new Promise((resolve) => {
      release = resolve;
    });
    const previous = queue;
    // A diagram that never finishes (an error, an unmount) frees the queue
    // after a while, so the next ones still render.
    queue = previous.then(() =>
      Promise.race([finished, new Promise((r) => setTimeout(r, 4000))]),
    );
    let active = true;
    previous.then(() => {
      if (active) setReady(true);
    });
    done.current = release;
    return () => {
      active = false;
      release();
    };
  }, []);
  return [ready, () => done.current()];
}

function MermaidRenderResult({renderResult}) {
  const ref = useRef(null);
  useEffect(() => {
    renderResult.bindFunctions?.(ref.current);
  }, [renderResult]);
  return (
    <div
      ref={ref}
      className={MermaidContainerClassName}
      // eslint-disable-next-line react/no-danger
      dangerouslySetInnerHTML={{__html: renderResult.svg}}
    />
  );
}

function MermaidRenderer({value, onDone}) {
  const renderResult = useMermaidRenderResult({text: value});
  useEffect(() => {
    if (renderResult !== null) onDone();
  }, [renderResult, onDone]);
  if (renderResult === null) {
    return null;
  }
  return <MermaidRenderResult renderResult={renderResult} />;
}

function Queued({value}) {
  const [ready, done] = useTurn();
  if (!ready) return null;
  return (
    <ErrorBoundary
      fallback={(params) => {
        done();
        return <ErrorBoundaryErrorMessageFallback {...params} />;
      }}>
      <MermaidRenderer value={value} onDone={done} />
    </ErrorBoundary>
  );
}

export default function Mermaid(props) {
  return <Queued {...props} />;
}
