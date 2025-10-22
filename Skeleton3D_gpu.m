function skel = Skeleton3D_gpu(skel,spare)
% SKELETON3D_GPU Calculate the 3D skeleton of a binary volume using parallel medial axis thinning.
% GPU-compatible version. Supports gpuArray inputs where applicable.

% Pad volume with zeros to avoid edge effects
skel = padarray(skel, [1 1 1]);

if nargin == 2
    spare = padarray(spare, [1 1 1]);
end

% Fill Euler lookup table
eulerLUT = FillEulerLUT;

width = size(skel,1);
height = size(skel,2);
depth = size(skel,3);

unchangedBorders = 0;

while unchangedBorders < 6
    unchangedBorders = 0;
    for currentBorder = 1:6
        cands = false(width, height, depth, 'like', skel);

        switch currentBorder
            case 4
                x = 2:size(skel,1);
                cands(x,:,:) = skel(x,:,:) - skel(x-1,:,:);
            case 3
                x = 1:size(skel,1)-1;
                cands(x,:,:) = skel(x,:,:) - skel(x+1,:,:);
            case 1
                y = 2:size(skel,2);
                cands(:,y,:) = skel(:,y,:) - skel(:,y-1,:);
            case 2
                y = 1:size(skel,2)-1;
                cands(:,y,:) = skel(:,y,:) - skel(:,y+1,:);
            case 6
                z = 2:size(skel,3);
                cands(:,:,z) = skel(:,:,z) - skel(:,:,z-1);
            case 5
                z = 1:size(skel,3)-1;
                cands(:,:,z) = skel(:,:,z) - skel(:,:,z+1);
        end

        if nargin == 2
            cands = cands & ~spare;
        end

        cands = cands(:) == 1 & skel(:) == 1;

        noChange = true;

        if any(cands)
            cands = find(cands);
            [x,y,z] = ind2sub([width height depth], cands);

            nhood = pk_get_nh_gpu(skel, cands);
            di1 = sum(nhood,2) == 2;
            nhood(di1,:) = [];
            cands(di1) = [];
            x(di1) = [];
            y(di1) = [];
            z(di1) = [];

            di2 = ~p_EulerInv(nhood, eulerLUT);
            nhood(di2,:) = [];
            cands(di2) = [];
            x(di2) = [];
            y(di2) = [];
            z(di2) = [];

            di3 = ~p_is_simple_gpu(nhood);
            x(di3) = [];
            y(di3) = [];
            z(di3) = [];

            if ~isempty(x)
                x1 = logical(mod(x,2)); x2 = ~x1;
                y1 = logical(mod(y,2)); y2 = ~y1;
                z1 = logical(mod(z,2)); z2 = ~z1;
                ilst(1).l = x1 & y1 & z1;
                ilst(2).l = x2 & y1 & z1;
                ilst(3).l = x1 & y2 & z1;
                ilst(4).l = x2 & y2 & z1;
                ilst(5).l = x1 & y1 & z2;
                ilst(6).l = x2 & y1 & z2;
                ilst(7).l = x1 & y2 & z2;
                ilst(8).l = x2 & y2 & z2;

                for i = 1:8
                    if any(ilst(i).l)
                        idx = ilst(i).l;
                        li = sub2ind([width height depth], x(idx), y(idx), z(idx));

                        skel(li) = 0;
                        nh = pk_get_nh_gpu(skel, li);
                        di_rc_euler = ~p_EulerInv(nh, eulerLUT);
                        di_rc = ~p_is_simple_gpu(nh);

                        no_single_change = true;
                        if any(di_rc)
                            skel(li(di_rc)) = true;
                            no_single_change = false;
                        end
                        if any(di_rc_euler)
                            skel(li(di_rc_euler)) = true;
                            no_single_change = false;
                        end

                        if no_single_change
                            noChange = false;
                        end
                    end
                end
            end
        end

        if noChange
            unchangedBorders = unchangedBorders + 1;
        end
    end
end

% Remove padding
skel = skel(2:end-1, 2:end-1, 2:end-1);
end
