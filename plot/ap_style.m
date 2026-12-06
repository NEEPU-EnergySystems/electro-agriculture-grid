function st = ap_style()
%AP_STYLE Common plotting style
st.font   = 'Times New Roman';
st.fw     = 'bold';
st.fs     = 12;
st.fsS    = 11;
st.lw     = 1.0;
st.axLw   = 0.5;
st.wSingle = 8.9;  st.wDouble = 18.3;   % cm
st.ink    = [0.15 0.15 0.17];
st.grey   = [0.80 0.81 0.83];
st.greyD  = [0.55 0.56 0.58];
st.sea    = [1 1 1];
st.navy = [0.122 0.227 0.353];  st.org = [0.784 0.376 0.227];  st.teal = [0.227 0.561 0.525];
st.sand = [0.953 0.937 0.902];  st.red = [0.753 0.224 0.169];  st.blue = [0.525 0.686 0.788];
st.cmTeal = ap_cmap([0.957 0.945 0.918; 0.624 0.812 0.765; 0.290 0.604 0.584; 0.165 0.435 0.478; 0.106 0.208 0.314], 256);
st.cmOrg  = ap_cmap([0.965 0.890 0.839; 0.910 0.635 0.486; 0.784 0.376 0.227; 0.478 0.180 0.094], 256);
st.cmDiv  = ap_cmap([0.710 0.325 0.184; 0.925 0.765 0.651; 0.957 0.945 0.918; 0.663 0.827 0.788; 0.122 0.306 0.400], 256);
st.cmHex  = ap_cmap([0.933 0.949 0.933; 0.549 0.761 0.722; 0.173 0.498 0.522; 0.106 0.208 0.314], 256);
st.cmVir  = ap_cmap([0.267 0.005 0.329; 0.229 0.322 0.546; 0.128 0.567 0.551; 0.369 0.789 0.383; 0.993 0.906 0.144], 256);
st.cArt   = [0.80 0.33 0.20];
st.cAgri  = [0.30 0.55 0.33];
st.cGrid  = [0.20 0.40 0.65];
st.cPol   = [0.55 0.42 0.65];
st.cWater = [0.18 0.55 0.70];
st.path.gradual = [0.30 0.55 0.33];
st.path.fast    = [0.80 0.33 0.20];
st.path.pulse   = [0.20 0.40 0.65];
st.regName = {'Mutual backing','Electro-agriculture backs crops','Crops back electro-agriculture','Competition'};
st.regCN   = {'Mutual backing','Electro-agriculture backs crop shortfalls','Agriculture backs grid stress','Competition-dominated'};
st.regCol  = [0.30 0.55 0.33; 0.20 0.40 0.65; 0.85 0.62 0.25; 0.72 0.30 0.30];
st.seq   = ap_cmap([0.98 0.96 0.90; 0.96 0.82 0.55; 0.89 0.55 0.32; 0.72 0.27 0.22; 0.40 0.10 0.20], 256);
st.seqG  = ap_cmap([0.97 0.97 0.92; 0.80 0.89 0.70; 0.50 0.74 0.52; 0.24 0.52 0.40; 0.08 0.30 0.30], 256);
st.seqB  = ap_cmap([0.97 0.98 0.99; 0.78 0.88 0.94; 0.47 0.70 0.84; 0.20 0.47 0.70; 0.07 0.25 0.47], 256);
st.div   = ap_cmap([0.13 0.35 0.62; 0.55 0.73 0.87; 0.97 0.96 0.94; 0.93 0.62 0.48; 0.68 0.18 0.18], 256);
st.divBG = ap_cmap([0.55 0.35 0.18; 0.85 0.72 0.55; 0.97 0.96 0.94; 0.58 0.80 0.76; 0.10 0.45 0.45], 256);
end

function m = ap_cmap(anchor, n)
x = linspace(0, 1, size(anchor,1));
xi = linspace(0, 1, n);
m = [interp1(x, anchor(:,1), xi, 'pchip')', interp1(x, anchor(:,2), xi, 'pchip')', interp1(x, anchor(:,3), xi, 'pchip')'];
m = min(max(m, 0), 1);
end
