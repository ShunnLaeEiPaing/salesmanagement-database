
const { EMPTY_RESULT_ERROR, UNIQUE_VIOLATION_ERROR, DUPLICATE_TABLE_ERROR,RAISE_EXCEPTION } = require('../errors');
const favouriteModel = require('../models/favourites');

module.exports.addToFavourite = function(req,res){
    const memberId = res.locals.member_id;
    const productId = req.body.productId;

    return favouriteModel
    .addToFavourite(memberId,productId)
    .then(function(products){
        console.log('Added to favourite', products);
        return res.sendStatus(200);
    })
    .catch(function(error){
        console.error(error);
         if (error instanceof RAISE_EXCEPTION) { 
               
            return res.status(400).json({ error: error.message }); 
        }
        return res.status(500).json({error : error.message});
    })
}

module.exports.updateFav = function(req,res){
    const favId = req.params.id;
    const memberId =res.locals.member_id;
    const remark = req.body.remark;

    return favouriteModel
    .updateFav(favId,memberId, remark)
    .then(function(products){
        console.log(products);
        console.log('update ok!');
        return res.status(200).json({msg: "updated!"});
    })
    .catch(function(error){
        console.error(error);
        if(error instanceof EMPTY_RESULT_ERROR){
            return res.status(404).json({error: error.message})
        }else if (error instanceof RAISE_EXCEPTION) { 
               
            return res.status(400).json({ error: error.message }); 
        }
        return res.status(500).json({error: error.message});
    })
}

module.exports.deleteFav = function (req,res){
    const member = res.locals.member_id;
    const fav_id = req.params.id;

    return favouriteModel
    .deleteFav(fav_id,member)
    .then(function(){
        console.log('deleted ok!');
        return res.status(200).json({msg: 'deleted'});
    })
    .catch(function(error){
        console.error(error);
         if (error instanceof RAISE_EXCEPTION) { 
               
            return res.status(400).json({ error: error.message }); 
        }
       return res.status(500).json({error: error.message});
    });
}

module.exports.getAllfavs = function(req, res) {
    const member = res.locals.member_id;
    return favouriteModel
        .getAllfavs(member)
        .then(function(result) {
            return res.json(result);
        })
        .catch(function(error) {
            console.error(error);
            if (error instanceof EMPTY_RESULT_ERROR) {
                return res.status(404).json({ error: error.message });
            } else if (error instanceof RAISE_EXCEPTION) { 
               
                return res.status(400).json({ error: error.message }); 
            }
            return res.status(500).json({ error: error.message });
        });
}


module.exports.getSinglefav = function (req, res) {
    const member = res.locals.member_id;
    const productId = req.params.id;

    return favouriteModel
        .getSinglefav(member,productId)
        .then(function (product) {
            return res.json(product);
        })
        .catch(function(error) {
            console.error(error);
            if (error instanceof EMPTY_RESULT_ERROR) {
                return res.status(404).json({ error: error.message });
            } else if (error instanceof RAISE_EXCEPTION) { 
               
                return res.status(400).json({ error: error.message }); 
            }
            return res.status(500).json({ error: error.message });
        });
}

module.exports.mostFavCount = function(req,res){
    const member = res.locals.member_id;
    return favouriteModel.mostFavCount(member)
    .then(function(result){
        return res.json(result);
    })
    .catch(function(error){
        console.error(error);
            if (error instanceof EMPTY_RESULT_ERROR) {
                return res.status(404).json({ error: error.message });
            } else if (error instanceof RAISE_EXCEPTION) { 
               
                return res.status(400).json({ error: error.message }); 
            }
            return res.status(500).json({ error: error.message });
    })
}

