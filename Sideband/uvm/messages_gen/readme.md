# What is that `.py` file?

Well, it's a generator. Instead of typing the `.svh` ourselves, we generate it via the python script. Basically alter the `Sideband_Message_Catalogue.csv` to your heart's desire. Then re-generate the file `.svh` file. Right now I feel that it's complete, if there's any issue feel free to review it.

## How to run it?

Run it from the root folder with:

`
python3 uvm/messages_gen/catalogue.py uvm/messages_gen/Sideband_Message_Catalogue.csv uvm/catalogue_gen.svh
`
