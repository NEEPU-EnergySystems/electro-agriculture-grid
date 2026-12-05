function d = ap_kde1(x, g)
%AP_KDE1 One-dimensional Gaussian kernel density (Silverman bandwidth)
x = x(isfinite(x(:)));  g = g(:)';
if numel(x) < 2; d = zeros(size(g)); return; end
if numel(x) > 4000; x = x(round(linspace(1, numel(x), 4000))); end
h = 1.06*max(std(x), eps)*numel(x)^(-1/5);
z = (g - x)/h;
d = sum(exp(-0.5*z.^2), 1)/(numel(x)*h*sqrt(2*pi));
end
