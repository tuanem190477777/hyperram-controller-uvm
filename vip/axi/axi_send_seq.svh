// Sends one prepared item. The caller waits for item.finished when it needs the response.
class axi_send_seq extends uvm_sequence #(axi_item);

    `uvm_object_utils(axi_send_seq)

    axi_item item;

    function new(string name = "axi_send_seq");
        super.new(name);
    endfunction

    virtual task body();
        start_item(item);
        finish_item(item);
    endtask

endclass
