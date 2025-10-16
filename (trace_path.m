Helper Function, trace Skeleton Paths (trace_path.m)
function path = trace_path(skel, start_idx, goal_idx)
%TRACE_PATH Naive path tracer between two skeleton voxels
% Inputs:
% - skel: binary 3D volume
% - start_idx, goal_idx: linear indices of start and end
% Output:
% - path: list of linear indices along the path
 visited = false(size(skel));
 came_from = containers.Map('KeyType','uint32','ValueType','uint32');
 queue = [start_idx];
 visited(start_idx) = true;
 while ~isempty(queue)
 current = queue(1);
 queue(1) = [];
 if current == goal_idx
 break;
 end
 [y, x, z] = ind2sub(size(skel), current);
 for dy = -1:1
 for dx = -1:1
 for dz = -1:1
 if dx == 0 && dy == 0 && dz == 0
 continue;
 end
 ny = y+dy; nx = x+dx; nz = z+dz;
 if ny < 1 || ny > size(skel,1) || ...
 nx < 1 || nx > size(skel,2) || ...
 nz < 1 || nz > size(skel,3)
 continue;
 end
 neighbor = sub2ind(size(skel), ny, nx, nz);
 if skel(neighbor) && ~visited(neighbor)
 queue(end+1) = neighbor;
 visited(neighbor) = true;
 came_from(neighbor) = current;
 end
 end
 end
 end
 end
 % Backtrack
 path = goal_idx;
 while path(1) ~= start_idx
 if ~isKey(came_from, path(1))
 path = []; % no path found
 return;
 end
 path = [came_from(path(1)), path];
 end
end
