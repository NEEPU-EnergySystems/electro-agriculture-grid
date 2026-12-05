function [Z, gx, gy] = ap_kde2(x, y, xr, yr, n)
%AP_KDE2 Two-dimensional Gaussian kernel density on a regular grid (Scott bandwidth)
if nargin < 5; n = 90; end
ok = isfinite(x) & isfinite(y);  x = x(ok);  y = y(ok);
if numel(x) > 3000; k = round(linspace(1, numel(x), 3000)); x = x(k); y = y(k); end
gx = linspace(xr(1), xr(2), n);  gy = linspace(yr(1), yr(2), n);
Z = zeros(n);
if numel(x) < 3; return; end
f = numel(x)^(-1/6);
hx = max(std(x), eps)*f;  hy = max(std(y), eps)*f;
Kx = exp(-0.5*((gx(:) - x(:)')/hx).^2);   % n×N
Ky = exp(-0.5*((gy(:) - y(:)')/hy).^2);   % n×N
Z = Ky*Kx'/(numel(x)*2*pi*hx*hy);
end
