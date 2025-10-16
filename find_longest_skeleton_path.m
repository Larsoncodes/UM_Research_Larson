Isolate Longest Skeleton Path for Centerline (find_longest_skeleton_path.m)
function longest_path_mask = find_longest_skeleton_path(skel)
%FIND_LONGEST_SKELETON_PATH Returns the longest endpoint-to-endpoint path from a 3D skeleton
% Inputs:
% - skel: binary 3D skeleton volume
% Output:
% - longest_path_mask: binary 3D volume of the longest path found
 conn = 26;
 [sy, sx, sz] = size(skel);
 [y_all, x_all, z_all] = ind2sub(size(skel), find(skel));
 skel_idx = sub2ind(size(skel), y_all, x_all, z_all);
 % Step 1: Find endpoints
 endpoint_mask = false(size(skel));
 for i = 1:length(skel_idx)
 [y, x, z] = ind2sub(size(skel), skel_idx(i));
 local = skel(max(y-1,1):min(y+1,sy), max(x-1,1):min(x+1,sx), max(z-1,1):min(z+1,sz));
 if nnz(local) == 2
 endpoint_mask(y, x, z) = true;
 end
 end
 endpoint_idx = find(endpoint_mask);
 if numel(endpoint_idx) < 2
 warning('Less than two endpoints found. Returning full skeleton.');
 longest_path_mask = skel;
 return;
 end
 % Step 2: Brute-force longest path between endpoints
 max_len = 0;
 longest_path_mask = false(size(skel));
 for i = 1:length(endpoint_idx)
 for j = i+1:length(endpoint_idx)
 start_idx = endpoint_idx(i);
 goal_idx = endpoint_idx(j);
 path = trace_path(skel, start_idx, goal_idx);
 if length(path) > max_len
 max_len = length(path);
 longest_path_mask = false(size(skel));
 longest_path_mask(path) = true;
 end
 end
 end
end
