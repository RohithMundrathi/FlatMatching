import{r as l,j as e}from"./react-core-B28Mofs6.js";import{C as f,a1 as x}from"./icons-DrPWf92s.js";function v({value:a,onChange:c,options:i,placeholder:u="Select",className:m=""}){const[n,s]=l.useState(!1),o=l.useRef(null);l.useEffect(()=>{const t=r=>{o.current&&!o.current.contains(r.target)&&s(!1)};return document.addEventListener("mousedown",t),()=>document.removeEventListener("mousedown",t)},[]);const d=i.find(t=>t.value===a);return e.jsxs("div",{ref:o,className:`relative ${m}`,children:[e.jsxs("button",{type:"button",onClick:()=>s(!n),className:`
          w-full h-12 px-4 flex items-center justify-between
          bg-white border border-slate-200 rounded-lg
          text-sm font-medium transition-colors
          hover:border-slate-300 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-indigo-500
        `,children:[e.jsx("span",{className:d?"text-slate-900":"text-slate-400",children:d?.label||u}),e.jsx(f,{className:`w-4 h-4 text-slate-400 transition-transform ${n?"rotate-180":""}`})]}),n&&e.jsxs(e.Fragment,{children:[e.jsx("div",{className:"fixed inset-0 z-40",onClick:()=>s(!1)}),e.jsx("div",{className:"absolute left-0 right-0 mt-2 bg-white border border-slate-200 rounded-xl shadow-xl z-50 overflow-hidden max-h-64 overflow-y-auto",children:i.map(t=>{const r=t.value===a;return e.jsxs("button",{type:"button",onClick:()=>{c(t.value),s(!1)},className:`
                    w-full px-4 py-3 flex items-center justify-between text-left text-sm
                    transition-colors border-b border-slate-100 last:border-b-0
                    ${r?"bg-indigo-600 text-white font-medium":"text-slate-700 hover:bg-indigo-50 hover:text-indigo-700"}
                  `,children:[e.jsx("span",{children:t.label}),r&&e.jsx(x,{className:"w-4 h-4"})]},t.value)})})]})]})}export{v as C};
