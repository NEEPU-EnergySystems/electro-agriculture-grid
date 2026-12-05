function varargout = ap_mlp(cmd, varargin)
%AP_MLP Multilayer perceptron with Adam optimisation in plain matrix form
%  net = ap_mlp('init', sizes, seed)
%  [Yh, cache] = ap_mlp('forward', net, X)        X：nx×n
%  g = ap_mlp('backward', net, cache, dY)          dY：ny×n
%  [net, st] = ap_mlp('adam', net, g, st, lr)
switch cmd
    case 'init'
        sizes = varargin{1};  rng(varargin{2});
        L = numel(sizes) - 1;
        net.L = L;
        for l = 1:L
            net.W{l} = randn(sizes(l+1), sizes(l))*sqrt(1/sizes(l));
            net.b{l} = zeros(sizes(l+1), 1);
        end
        varargout{1} = net;
    case 'forward'
        net = varargin{1};  X = varargin{2};
        A = X;  cache.A = cell(net.L+1, 1);  cache.A{1} = X;
        for l = 1:net.L
            Z = net.W{l}*A + net.b{l};
            if l < net.L; A = tanh(Z); else; A = Z; end
            cache.A{l+1} = A;
        end
        varargout{1} = A;  varargout{2} = cache;
    case 'backward'
        net = varargin{1};  cache = varargin{2};  dA = varargin{3};
        g.W = cell(1, net.L);  g.b = cell(1, net.L);
        for l = net.L:-1:1
            if l < net.L
                dZ = dA.*(1 - cache.A{l+1}.^2);
            else
                dZ = dA;
            end
            g.W{l} = dZ*cache.A{l}';
            g.b{l} = sum(dZ, 2);
            dA = net.W{l}'*dZ;
        end
        varargout{1} = g;
    case 'adam'
        net = varargin{1};  g = varargin{2};  st = varargin{3};  lr = varargin{4};
        b1 = 0.9;  b2 = 0.999;  ep = 1e-8;
        if isempty(st)
            st.t = 0;
            for l = 1:net.L
                st.mW{l} = zeros(size(net.W{l}));  st.vW{l} = st.mW{l};
                st.mb{l} = zeros(size(net.b{l}));  st.vb{l} = st.mb{l};
            end
        end
        st.t = st.t + 1;
        for l = 1:net.L
            st.mW{l} = b1*st.mW{l} + (1-b1)*g.W{l};   st.vW{l} = b2*st.vW{l} + (1-b2)*g.W{l}.^2;
            st.mb{l} = b1*st.mb{l} + (1-b1)*g.b{l};   st.vb{l} = b2*st.vb{l} + (1-b2)*g.b{l}.^2;
            mh = st.mW{l}/(1-b1^st.t);  vh = st.vW{l}/(1-b2^st.t);
            net.W{l} = net.W{l} - lr*mh./(sqrt(vh) + ep);
            mh = st.mb{l}/(1-b1^st.t);  vh = st.vb{l}/(1-b2^st.t);
            net.b{l} = net.b{l} - lr*mh./(sqrt(vh) + ep);
        end
        varargout{1} = net;  varargout{2} = st;
    otherwise
        error('Unknown command %s', cmd);
end
end
