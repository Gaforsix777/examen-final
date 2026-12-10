import React from 'react';
import { expect, test } from 'vitest';
import { renderToStaticMarkup } from 'react-dom/server';
import App, { repository } from './App.jsx';

test('la página React presenta el flujo CI/CD y enlaza su evidencia en GitHub', () => {
  const html = renderToStaticMarkup(<App />);
  expect(html).toMatch(/<h1>De código/);
  for (const text of ['producción.', 'React + Vite', 'Vitest', 'Docker Hub', 'Oracle Cloud']) expect(html).toContain(text);
  expect(html).toContain(`href="${repository}/actions"`);
  expect(html).toContain('aria-pressed="true">main');
});
