function [stock, queue, arrived] = ap_queue_pop(stock, queue)
%AP_QUEUE_POP Advance the construction queue by one year
arrived = queue(:,1);
stock   = stock + arrived;
queue   = [queue(:,2:end), zeros(size(queue,1),1)];
end
