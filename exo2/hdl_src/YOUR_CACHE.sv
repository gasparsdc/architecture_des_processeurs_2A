module cache #(
    localparam ByteOffsetBits = 4,
    localparam IndexBits = 6,
    localparam TagBits = 22,

    localparam NrWordsPerLine = 4,
    localparam NrLines = 64,

    localparam LineSize = 32 * NrWordsPerLine // 128 bits (4 words of 32 bits)
) (
    input logic clk_i,
    input logic rstn_i,

    input logic [31:0] addr_i,

    // Read port
    input logic read_en_i,
    output logic read_valid_o,
    output logic [31:0] read_word_o,

    // Memory
    output logic [31:0] mem_addr_o,

    // Memory read port
    output logic mem_read_en_o,
    input logic mem_read_valid_i,
    input logic [LineSize-1:0] mem_read_data_i
);

    // Étape 1 : Créez les registres pour stocker les données
    logic [LineSize-1:0] register_r [NrLines-1:0]; // Stockage addresse
    logic [TagBits-1:0] tag_r [NrLines-1:0]; // Stockage tags
    logic valid_r [NrLines-1:0]; // Bits de validité

    // Signaux internes
    logic [TagBits-1:0] tag_w;
    logic [IndexBits-1:0] index_w;
    logic [ByteOffsetBits-1:0] byte_offset_w;
    logic hit_w;
    logic mem_request_pending;
    logic [IndexBits-1:0] mem_index_w;
    logic [TagBits-1:0] mem_tag_w;

    // Étape 2 : Implémentez le découpage de l’adresse
    always_comb begin
        tag_w = addr_i[31:32-TagBits];
        index_w = addr_i[31-TagBits:32-TagBits-IndexBits];
        byte_offset_w = addr_i[ByteOffsetBits-1:0];
        hit_w = valid_r[index_w] && (tag_r[index_w] == tag_w); // Check si les tags match & si la ligne est valide
    end

    // Étape 3 : Créez un signal interne pour indiquer si la requête est un 'hit' ou un 'miss'
    // Étape 4 : Assignez les sorties de réponse au processeur pour traiter le cas 'hit'
    // Étape 5 : Assignez les sorties de requête à la mémoire
    // Étape 6 : Ajustez les affectations des sorties de réponse au processeur pour transmettre le résultat de la mémoire
    // Étape 7 : Implémentez le stockage de cette valeur dans la mémoire du cache
    always_ff @(posedge clk_i or negedge rstn_i) begin
        if (rstn_i == 1'b0) begin
            // Reset all cache lines to 0
            for (int i = 0; i < NrLines; i++) begin
                register_r[i] <= {LineSize{1'b0}};
                tag_r[i] <= {TagBits{1'b0}}; // Reset tout les tags à 0
                valid_r[i] <= 1'b0; // Invalidation de toutes les lignes
            end
            mem_request_pending <= 1'b0;
            read_valid_o <= 1'b0;
        end else begin
            if (read_en_i == 1'b1) begin
                if (hit_w == 1'b1) begin
                    // Lecture du mot dans le cache
                    read_word_o <= register_r[index_w][32*byte_offset_w[3:2] +: 32]; // Extraction des 32 bits à partir de l'offset
                    read_valid_o <= 1'b1;
                end else begin
                    // Cache miss: requête de l'addresse depuis la mémoire
                    mem_request_pending <= 1'b1;
                    mem_index_w <= index_w;
                    mem_tag_w <= tag_w;
                    read_valid_o <= 1'b0;
                end
            end else begin
                read_valid_o <= 1'b0;
            end

            if (mem_read_valid_i == 1'b1 && mem_request_pending == 1'b1) begin
                // Stockage de l'addresse dans le cache
                register_r[mem_index_w] <= mem_read_data_i;
                tag_r[mem_index_w] <= mem_tag_w;
                valid_r[mem_index_w] <= 1'b1; // Activation du bit de validité
                // Envoi de l'addresse au pipeline
                read_word_o <= mem_read_data_i[32*byte_offset_w[3:2] +: 32]; // Extraction des 32 bits à partir de l'offset
                read_valid_o <= 1'b1;
                mem_request_pending <= 1'b0;
            end
        end
    end

    // Interface mémoire
    assign mem_addr_o = {tag_w, index_w, {ByteOffsetBits{1'b0}}}; // Alignement de l'addresse pour la mémoire
    assign mem_read_en_o = read_en_i && !hit_w; // Déclenchement la lecture de la mémoire en cas d'échec du cache

endmodule
