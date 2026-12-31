import React from 'react';
import ReactDOM from 'react-dom/client';
import './tokens/tokens.css';
import './styles/editorial.css';
import './styles/admin.css';
import './styles/print.css';
import App from './App';

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
);
