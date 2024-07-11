window.addEventListener('DOMContentLoaded', function () {

    const token = localStorage.getItem('token');
    const favId = parseInt(localStorage.getItem('favId'));


    const form = document.querySelector('form'); 
    form.querySelector('input[name=favId]').value = favId;
    form.onsubmit = function (e) {
        e.preventDefault(); 

       
        fetch(`/favourite/delete/${favId}`, {
            method: "DELETE",
            headers: {
                Authorization: `Bearer ${token}`,
                "Content-Type": "application/json",
            },
          
        })
            .then(function (response) {
                if (response.ok) {
                    alert(`favourite item deleted!`);
                    window.location.href = '/favourite';
                    
                } else {
                    // If fail, show the error message
                    response.json().then(function (data) {
                        alert(`Error deleting favourite item - ${data.error}`);
                    });
                }
            })
            .catch(function (error) {
                alert(`Error deleting from review`);
            });
    };
});
