function nhood = pk_get_nh_gpu(img, idx)
%PK_GET_NH_GPU Get the 3x3x3 neighborhood of each voxel in a binary volume.
%   Compatible with both CPU and GPU arrays.

width = size(img,1);
height = size(img,2);
depth = size(img,3);

[x,y,z] = ind2sub([width height depth], idx);
nhood = false(length(idx), 27, 'like', img);

% Create offset grid for the 3x3x3 neighborhood
offsets = -1:1;
count = 1;
for dx = offsets
    for dy = offsets
        for dz = offsets
            % Compute linear indices for neighbor positions
            nx = x + dx;
            ny = y + dy;
            nz = z + dz;

            % Clamp out-of-bound indices
            valid = nx >= 1 & nx <= width & ny >= 1 & ny <= height & nz >= 1 & nz <= depth;
            linear_idx = sub2ind([width height depth], nx(valid), ny(valid), nz(valid));
            
            % Assign valid neighbors
            nhood(valid, count) = img(linear_idx);
            count = count + 1;
        end
    end
end
end