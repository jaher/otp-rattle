%% Phase J(25): Final 2 BIF/NIF/Driver Corners (Asymmetric/AEAD `crypto` +
%% Real Host Linux IPv6 & Active-Mode Sockets) + Unblocked `pg2`, `user_drv`, `user_sup`.
%% Differential-tested `=:=` vs OTP 29.2 with NO OTP stdlib/ebin or kernel/ebin!
-module(phase_j_p25_corners_native).
-export([
    test_chacha20_poly1305_and_modpow/0,
    test_x25519_and_ed25519/0,
    test_rsa_pkcs1/0,
    test_ecdsa_ecdh_p256_and_k1/0,
    test_ipv6_and_active_sockets/0,
    test_pg2_user_drv_user_sup/0
]).

test_chacha20_poly1305_and_modpow() ->
    K = <<1:256>>,
    IV = <<2:96>>,
    PT = <<"hello chacha20-poly1305 from rattle beam">>,
    AAD = <<"header-aad">>,
    {CT, Tag} = crypto:crypto_one_time_aead(chacha20_poly1305, K, IV, PT, AAD, true),
    Dec = crypto:crypto_one_time_aead(chacha20_poly1305, K, IV, CT, AAD, Tag, false),
    BadAad = crypto:crypto_one_time_aead(chacha20_poly1305, K, IV, CT, <<"bad">>, Tag, false),
    BadTag = crypto:crypto_one_time_aead(chacha20_poly1305, K, IV, CT, AAD, <<0:128>>, false),
    MP1 = crypto:mod_pow(2, 10, 1000),
    MP2 = crypto:mod_pow(0, 1, 5),
    MP3 = crypto:mod_pow(7, 13, 1000003),
    SupCiphers = lists:member(chacha20_poly1305, crypto:supports(ciphers)),
    SupPK = lists:member(eddsa, crypto:supports(public_keys))
        andalso lists:member(rsa, crypto:supports(public_keys))
        andalso lists:member(ecdsa, crypto:supports(public_keys)),
    SupCurves = lists:member(secp256r1, crypto:supports(curves))
        andalso lists:member(secp256k1, crypto:supports(curves))
        andalso lists:member(ed25519, crypto:supports(curves)),
    {CT, Tag, Dec =:= PT, BadAad, BadTag, MP1, MP2, MP3, SupCiphers, SupPK, SupCurves}.

test_x25519_and_ed25519() ->
    SeedA = <<1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32>>,
    SeedB = <<32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17,16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1>>,
    {XPubA, XPrivA} = crypto:generate_key(eddh, x25519, SeedA),
    {XPubB, XPrivB} = crypto:generate_key(eddh, x25519, SeedB),
    XShA = crypto:compute_key(eddh, XPubB, XPrivA, x25519),
    XShB = crypto:compute_key(eddh, XPubA, XPrivB, x25519),
    {EdPub, EdPriv} = crypto:generate_key(eddsa, ed25519, SeedA),
    EdSig = crypto:sign(eddsa, none, <<"ed25519-rattle-msg">>, [EdPriv, ed25519]),
    EdV1 = crypto:verify(eddsa, none, <<"ed25519-rattle-msg">>, EdSig, [EdPub, ed25519]),
    EdV2 = crypto:verify(eddsa, none, <<"ed25519-tampered">>, EdSig, [EdPub, ed25519]),
    {XPubA, XPubB, XShA =:= XShB, XShA, EdPub, EdSig, EdV1, EdV2}.

test_rsa_pkcs1() ->
    %% RSA-1024 PKCS#1 v1.5 sign/verify & encrypt/decrypt (deterministic key)
    E = <<1,0,1>>,
    N = <<222,31,18,231,40,83,73,205,48,60,120,36,100,48,143,24,48,189,66,142,141,
          230,71,136,154,228,88,46,110,207,142,252,182,186,110,227,56,62,242,188,111,
          206,58,50,221,83,109,137,69,139,66,137,172,239,229,227,138,210,30,210,246,
          197,2,108,146,242,43,47,181,102,228,252,224,14,4,21,129,165,226,176,5,198,
          76,111,178,19,214,251,115,37,115,199,168,147,173,121,61,10,234,35,193,98,
          183,92,181,38,114,69,60,30,252,117,117,39,253,17,55,140,25,211,254,176,73,
          193,90,43,78,187>>,
    D = <<100,217,190,255,109,115,195,130,130,112,50,44,115,193,8,119,119,73,183,58,
          122,123,31,231,138,76,59,45,121,234,139,133,122,129,211,111,31,78,149,111,
          177,99,245,80,186,228,242,74,237,100,121,101,129,59,187,41,65,18,126,36,83,
          30,200,38,35,19,249,149,58,37,122,183,124,136,247,36,43,52,0,237,68,234,61,
          5,179,199,162,216,238,196,235,93,199,48,191,229,5,19,223,72,120,75,113,235,
          161,27,31,105,70,150,62,87,245,150,111,218,239,175,218,58,162,121,114,135,
          149,157,157,33>>,
    RsaSig = crypto:sign(rsa, sha256, <<"rsa-sign-payload">>, [E, N, D]),
    RsaV1 = crypto:verify(rsa, sha256, <<"rsa-sign-payload">>, RsaSig, [E, N]),
    RsaV2 = crypto:verify(rsa, sha256, <<"wrong-payload">>, RsaSig, [E, N]),
    RsaCT = crypto:public_encrypt(rsa, <<"rsa-secret-msg">>, [E, N], rsa_pkcs1_padding),
    RsaPT = crypto:private_decrypt(rsa, RsaCT, [E, N, D], rsa_pkcs1_padding),
    {RsaSig, RsaV1, RsaV2, RsaPT}.

test_ecdsa_ecdh_p256_and_k1() ->
    %% ECDH + ECDSA over secp256r1 (P-256) and secp256k1 + cross-verify OpenSSL OTP 29.2 sig
    SeedA = <<1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32>>,
    SeedB = <<32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17,16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1>>,
    {P256PubA, P256PrivA} = crypto:generate_key(ecdh, secp256r1, SeedA),
    {P256PubB, P256PrivB} = crypto:generate_key(ecdh, secp256r1, SeedB),
    P256ShA = crypto:compute_key(ecdh, P256PubB, P256PrivA, secp256r1),
    P256ShB = crypto:compute_key(ecdh, P256PubA, P256PrivB, secp256r1),
    P256Sig = crypto:sign(ecdsa, sha256, <<"ecdsa-p256-msg">>, [P256PrivA, secp256r1]),
    P256V1 = crypto:verify(ecdsa, sha256, <<"ecdsa-p256-msg">>, P256Sig, [P256PubA, secp256r1]),
    P256V2 = crypto:verify(ecdsa, sha256, <<"bad">>, P256Sig, [P256PubA, secp256r1]),
    OtpP256Sig = <<48,68,2,32,54,35,182,120,204,203,141,163,193,18,182,145,30,238,157,41,
                   219,50,22,134,219,176,34,239,163,211,7,237,83,60,74,96,2,32,64,188,196,
                   237,116,38,131,102,106,23,70,115,84,32,164,146,138,198,33,67,14,193,214,
                   191,86,184,133,234,33,31,98,255>>,
    CrossV = crypto:verify(ecdsa, sha256, <<"ecdsa msg">>, OtpP256Sig, [P256PubA, secp256r1]),

    {K1PubA, K1PrivA} = crypto:generate_key(ecdh, secp256k1, SeedA),
    {K1PubB, K1PrivB} = crypto:generate_key(ecdh, secp256k1, SeedB),
    K1ShA = crypto:compute_key(ecdh, K1PubB, K1PrivA, secp256k1),
    K1ShB = crypto:compute_key(ecdh, K1PubA, K1PrivB, secp256k1),
    K1Sig = crypto:sign(ecdsa, sha256, <<"ecdsa-k1-msg">>, [K1PrivA, secp256k1]),
    K1V1 = crypto:verify(ecdsa, sha256, <<"ecdsa-k1-msg">>, K1Sig, [K1PubA, secp256k1]),
    {P256PubA, P256ShA =:= P256ShB, P256ShA, P256V1, P256V2, CrossV,
     K1PubA, K1ShA =:= K1ShB, K1ShA, K1V1}.

test_ipv6_and_active_sockets() ->
    %% 1. Real Host Linux IPv6 (`::1`) TCP passive echo
    {ok, LS6} = gen_tcp:listen(0, [inet6, {ip, {0,0,0,0,0,0,0,1}}, binary, {active, false}, {reuseaddr, true}]),
    {ok, {{0,0,0,0,0,0,0,1}, Port6}} = inet:sockname(LS6),
    {ok, CS6} = gen_tcp:connect({0,0,0,0,0,0,0,1}, Port6, [inet6, binary, {active, false}]),
    {ok, AS6} = gen_tcp:accept(LS6, 2000),
    ok = gen_tcp:send(CS6, <<"ipv6-tcp-ping">>),
    {ok, Got6} = gen_tcp:recv(AS6, 13, 2000),
    ok = gen_tcp:send(AS6, <<"ipv6-tcp-pong">>),
    {ok, Rep6} = gen_tcp:recv(CS6, 13, 2000),
    ok = gen_tcp:close(CS6),
    ok = gen_tcp:close(AS6),
    ok = gen_tcp:close(LS6),

    %% 2. Real Host Linux IPv6 (`::1`) UDP echo
    {ok, U6A} = gen_udp:open(0, [inet6, {ip, {0,0,0,0,0,0,0,1}}, binary, {active, false}]),
    {ok, U6B} = gen_udp:open(0, [inet6, {ip, {0,0,0,0,0,0,0,1}}, binary, {active, false}]),
    {ok, {{0,0,0,0,0,0,0,1}, UP6B}} = inet:sockname(U6B),
    ok = gen_udp:send(U6A, {0,0,0,0,0,0,0,1}, UP6B, <<"ipv6-udp-hello">>),
    {ok, {{0,0,0,0,0,0,0,1}, _UP6A, GotU6}} = gen_udp:recv(U6B, 0, 2000),
    ok = gen_udp:close(U6A),
    ok = gen_udp:close(U6B),

    %% 3. Active-mode TCP (`{active, once}` -> `{tcp, S, Data}` + `{active, true}` -> `{tcp_closed, S}`)
    {ok, LSA} = gen_tcp:listen(0, [binary, {active, false}]),
    {ok, PortA} = inet:port(LSA),
    {ok, CSA} = gen_tcp:connect({127,0,0,1}, PortA, [binary, {active, once}]),
    {ok, ASA} = gen_tcp:accept(LSA, 2000),
    ok = gen_tcp:send(ASA, <<"active-once-msg">>),
    ActMsg1 = receive
        {tcp, CSA, D1} -> D1
    after 2000 -> timeout
    end,
    ok = inet:setopts(CSA, [{active, true}]),
    ok = gen_tcp:close(ASA),
    ActClosed = receive
        {tcp_closed, CSA} -> closed_ok
    after 2000 -> timeout
    end,
    ok = gen_tcp:close(CSA),
    ok = gen_tcp:close(LSA),

    %% 4. Active-mode UDP (`{active, true}` -> `{udp, S, Ip, Port, Data}`)
    {ok, UA1} = gen_udp:open(0, [binary, {active, true}]),
    {ok, UA2} = gen_udp:open(0, [binary, {active, false}]),
    {ok, UPA1} = inet:port(UA1),
    ok = gen_udp:send(UA2, {127,0,0,1}, UPA1, <<"active-udp-pkt">>),
    ActUdp = receive
        {udp, UA1, {127,0,0,1}, _P, UD} -> UD
    after 2000 -> timeout
    end,
    ok = gen_udp:close(UA1),
    ok = gen_udp:close(UA2),

    {Got6, Rep6, GotU6, ActMsg1, ActClosed, ActUdp}.

test_pg2_user_drv_user_sup() ->
    Pg2E = lists:sort(pg2:module_info(exports)),
    UdE = lists:sort(user_drv:module_info(exports)),
    UsE = lists:sort(user_sup:module_info(exports)),
    Cb = user_drv:callback_mode(),
    Fl = user_drv:flush(),
    {Pg2E, length(UdE), length(UsE), Cb, Fl}.
