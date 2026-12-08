import nextVitals from 'eslint-config-next/core-web-vitals';
import nextTs from 'eslint-config-next/typescript';

const eslintConfig = [
  ...nextVitals,
  ...nextTs,
  { ignores: ['.next/**', 'admin/**', 'node_modules/**', 'coverage/**', 'next-env.d.ts'] },
  { rules: { 'react-hooks/purity': 'off', 'react-hooks/set-state-in-effect': 'off' } },
];

export default eslintConfig;
